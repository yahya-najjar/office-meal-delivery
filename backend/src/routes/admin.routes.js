const express = require('express');
const { hashPassword } = require('../auth');
const { getSettings, isUniqueViolation } = require('../db');

function handleDbError(err, res) {
  if (isUniqueViolation(err)) {
    return res.status(409).json({ error: 'A record with that name or username already exists' });
  }
  return res.status(500).json({ error: err?.message || 'Database error' });
}

function createAdminRouter(db, io, { authenticate, requireRole }) {
  const router = express.Router();
  router.use('/admin', authenticate, requireRole('admin'));

  // Overview stats + DB persistence status
  router.get('/admin/stats', async (_req, res) => {
    const [depts, users, shops, items, rounds, orders, notifications] = await Promise.all([
      db.queryOne('SELECT COUNT(*) AS c FROM departments'),
      db.queryOne('SELECT COUNT(*) AS c FROM users'),
      db.queryOne('SELECT COUNT(*) AS c FROM shops'),
      db.queryOne('SELECT COUNT(*) AS c FROM items'),
      db.queryOne('SELECT COUNT(*) AS c FROM ordering_rounds'),
      db.queryOne('SELECT COUNT(*) AS c FROM orders'),
      db.queryOne('SELECT COUNT(*) AS c FROM notifications'),
    ]);

    const stats = {
      departments: Number(depts.c),
      users: Number(users.c),
      shops: Number(shops.c),
      items: Number(items.c),
      rounds: Number(rounds.c),
      orders: Number(orders.c),
      notifications: Number(notifications.c),
      dbEngine: db.engine,
      dbPersistent: Boolean(db.persistent),
    };
    res.json({ stats, settings: await getSettings(db) });
  });

  // --- CLEAR ORDERS / MAINTENANCE ---
  // scope = 'all' (default) clears all rounds, orders, order_items, item progress, and notifications.
  // scope = 'closed' clears only closed & completed rounds (leaving an open round intact).
  // Departments, Users, Shops, Meals, and Settings are NEVER touched!
  router.delete('/admin/orders', async (req, res) => {
    const scope = String(req.query.scope || req.body?.scope || 'all').trim();
    if (!['all', 'closed'].includes(scope)) {
      return res.status(400).json({ error: 'scope must be all or closed' });
    }

    const summary = await db.transaction(async (tx) => {
      if (scope === 'closed') {
        const orderCnt = await tx.queryOne(
          `SELECT COUNT(*) AS c FROM orders
           WHERE round_id IN (SELECT id FROM ordering_rounds WHERE status IN ('closed', 'completed'))`
        );
        const delRounds = await tx.execute(
          "DELETE FROM ordering_rounds WHERE status IN ('closed', 'completed')"
        );
        const delNotifs = await tx.execute(
          'DELETE FROM notifications WHERE round_id IS NULL'
        );
        return {
          scope,
          deletedRounds: delRounds.changes,
          deletedOrders: Number(orderCnt.c),
          deletedNotifications: delNotifs.changes,
        };
      }

      const [orderCnt, notifCnt] = await Promise.all([
        tx.queryOne('SELECT COUNT(*) AS c FROM orders'),
        tx.queryOne('SELECT COUNT(*) AS c FROM notifications'),
      ]);
      await tx.execute('DELETE FROM notifications');
      await tx.execute('DELETE FROM round_item_progress');
      await tx.execute('DELETE FROM order_items');
      await tx.execute('DELETE FROM orders');
      const delRounds = await tx.execute('DELETE FROM ordering_rounds');

      return {
        scope,
        deletedRounds: delRounds.changes,
        deletedOrders: Number(orderCnt.c),
        deletedNotifications: Number(notifCnt.c),
      };
    });

    await db.vacuum();
    io.emit('round:updated', { round: null, action: 'cleared' });
    res.json({ ok: true, ...summary });
  });

  // --- SETTINGS ---
  router.get('/admin/settings', async (_req, res) => {
    res.json({ settings: await getSettings(db) });
  });

  router.put('/admin/settings', async (req, res) => {
    const appName = String(req.body?.appName || '').trim();
    const currency = String(req.body?.currency || '').trim();
    if (!appName || !currency) {
      return res.status(400).json({ error: 'appName and currency are required' });
    }
    await db.execute(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT (key) DO UPDATE SET value = excluded.value',
      ['app_name', appName]
    );
    await db.execute(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT (key) DO UPDATE SET value = excluded.value',
      ['currency', currency]
    );
    const settings = await getSettings(db);
    io.emit('catalog:updated', { type: 'settings', settings });
    res.json({ settings });
  });

  // --- DEPARTMENTS ---
  router.get('/admin/departments', async (_req, res) => {
    const rows = await db.queryAll(
      `SELECT d.*, (SELECT COUNT(*) FROM users u WHERE u.department_id = d.id) AS user_count
       FROM departments d
       ORDER BY d.name ASC`
    );
    res.json({
      departments: rows.map((d) => ({
        id: Number(d.id),
        name: d.name,
        description: d.description,
        userCount: Number(d.user_count),
        createdAt: d.created_at,
      })),
    });
  });

  router.post('/admin/departments', async (req, res) => {
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    if (!name) return res.status(400).json({ error: 'Department name is required' });

    try {
      const id = await db.insert(
        'INSERT INTO departments (name, description) VALUES (?, ?)',
        [name, description]
      );
      const dept = await db.queryOne('SELECT * FROM departments WHERE id = ?', [id]);
      res.status(201).json({
        department: {
          id: Number(dept.id),
          name: dept.name,
          description: dept.description,
          userCount: 0,
          createdAt: dept.created_at,
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.put('/admin/departments/:id', async (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    if (!name) return res.status(400).json({ error: 'Department name is required' });

    try {
      const result = await db.execute(
        'UPDATE departments SET name = ?, description = ? WHERE id = ?',
        [name, description, id]
      );
      if (result.changes === 0) {
        return res.status(404).json({ error: 'Department not found' });
      }
      const dept = await db.queryOne(
        `SELECT d.*, (SELECT COUNT(*) FROM users u WHERE u.department_id = d.id) AS user_count
         FROM departments d WHERE d.id = ?`,
        [id]
      );
      res.json({
        department: {
          id: Number(dept.id),
          name: dept.name,
          description: dept.description,
          userCount: Number(dept.user_count),
          createdAt: dept.created_at,
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.delete('/admin/departments/:id', async (req, res) => {
    const id = Number(req.params.id);
    const result = await db.execute('DELETE FROM departments WHERE id = ?', [id]);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Department not found' });
    }
    res.json({ ok: true });
  });

  // --- USERS ---
  router.get('/admin/users', async (_req, res) => {
    const rows = await db.queryAll(
      `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
              d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON d.id = u.department_id
       ORDER BY u.role ASC, u.full_name ASC`
    );

    res.json({
      users: rows.map((u) => ({
        id: Number(u.id),
        username: u.username,
        fullName: u.full_name,
        role: u.role,
        departmentId: u.department_id ? Number(u.department_id) : null,
        departmentName: u.department_name || null,
        isActive: Boolean(Number(u.is_active)),
        createdAt: u.created_at,
      })),
    });
  });

  router.post('/admin/users', async (req, res) => {
    const username = String(req.body?.username || '').trim();
    const fullName = String(req.body?.fullName || '').trim();
    const password = String(req.body?.password || '');
    const role = String(req.body?.role || 'employee').trim();
    const departmentId = req.body?.departmentId ? Number(req.body.departmentId) : null;
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!username || !fullName || !password) {
      return res.status(400).json({ error: 'username, fullName, and password are required' });
    }
    if (password.length < 4) {
      return res.status(400).json({ error: 'Password must be at least 4 characters' });
    }
    if (!['employee', 'ddu', 'admin'].includes(role)) {
      return res.status(400).json({ error: 'Role must be employee, ddu, or admin' });
    }

    try {
      const id = await db.insert(
        `INSERT INTO users (username, full_name, password_hash, role, department_id, is_active)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [username, fullName, hashPassword(password), role, departmentId, isActive ? 1 : 0]
      );

      const u = await db.queryOne(
        `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
                d.name AS department_name
         FROM users u LEFT JOIN departments d ON d.id = u.department_id
         WHERE u.id = ?`,
        [id]
      );

      res.status(201).json({
        user: {
          id: Number(u.id),
          username: u.username,
          fullName: u.full_name,
          role: u.role,
          departmentId: u.department_id ? Number(u.department_id) : null,
          departmentName: u.department_name || null,
          isActive: Boolean(Number(u.is_active)),
          createdAt: u.created_at,
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.put('/admin/users/:id', async (req, res) => {
    const id = Number(req.params.id);
    const username = String(req.body?.username || '').trim();
    const fullName = String(req.body?.fullName || '').trim();
    const role = String(req.body?.role || 'employee').trim();
    const departmentId = req.body?.departmentId ? Number(req.body.departmentId) : null;
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!username || !fullName) {
      return res.status(400).json({ error: 'username and fullName are required' });
    }
    if (!['employee', 'ddu', 'admin'].includes(role)) {
      return res.status(400).json({ error: 'Role must be employee, ddu, or admin' });
    }
    if (id === req.user.id && (!isActive || role !== 'admin')) {
      return res
        .status(400)
        .json({ error: 'You cannot deactivate or remove admin role from your own account' });
    }

    try {
      const result = await db.execute(
        `UPDATE users
         SET username = ?, full_name = ?, role = ?, department_id = ?, is_active = ?
         WHERE id = ?`,
        [username, fullName, role, departmentId, isActive ? 1 : 0, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'User not found' });
      }

      const u = await db.queryOne(
        `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
                d.name AS department_name
         FROM users u LEFT JOIN departments d ON d.id = u.department_id
         WHERE u.id = ?`,
        [id]
      );

      res.json({
        user: {
          id: Number(u.id),
          username: u.username,
          fullName: u.full_name,
          role: u.role,
          departmentId: u.department_id ? Number(u.department_id) : null,
          departmentName: u.department_name || null,
          isActive: Boolean(Number(u.is_active)),
          createdAt: u.created_at,
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.patch('/admin/users/:id/password', async (req, res) => {
    const id = Number(req.params.id);
    const password = String(req.body?.password || '');
    if (password.length < 4) {
      return res.status(400).json({ error: 'Password must be at least 4 characters' });
    }

    const result = await db.execute(
      'UPDATE users SET password_hash = ? WHERE id = ?',
      [hashPassword(password), id]
    );

    if (result.changes === 0) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json({ ok: true });
  });

  router.delete('/admin/users/:id', async (req, res) => {
    const id = Number(req.params.id);
    if (id === req.user.id) {
      return res.status(400).json({ error: 'You cannot delete your own admin account' });
    }
    const result = await db.execute('DELETE FROM users WHERE id = ?', [id]);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json({ ok: true });
  });

  // --- SHOPS & ITEMS ---
  router.get('/admin/shops', async (_req, res) => {
    const shopRows = await db.queryAll('SELECT * FROM shops ORDER BY name ASC');
    const shops = shopRows.map((s) => ({
      id: Number(s.id),
      name: s.name,
      description: s.description,
      category: s.category,
      phone: s.phone,
      icon: s.icon,
      isActive: Boolean(Number(s.is_active)),
      createdAt: s.created_at,
      items: [],
    }));

    const items = await db.queryAll('SELECT * FROM items ORDER BY category ASC, name ASC');

    const shopMap = new Map(shops.map((s) => [s.id, s]));
    for (const i of items) {
      const s = shopMap.get(Number(i.shop_id));
      if (s) {
        s.items.push({
          id: Number(i.id),
          shopId: Number(i.shop_id),
          name: i.name,
          description: i.description,
          price: Number(i.price),
          isCustomPrice: Boolean(Number(i.is_custom_price)),
          category: i.category,
          isAvailable: Boolean(Number(i.is_available)),
          createdAt: i.created_at,
        });
      }
    }

    res.json({ shops });
  });

  router.post('/admin/shops', async (req, res) => {
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const category = String(req.body?.category || 'Restaurant').trim();
    const phone = String(req.body?.phone || '').trim();
    const icon = String(req.body?.icon || 'restaurant').trim();
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!name) return res.status(400).json({ error: 'Shop name is required' });

    try {
      const id = await db.insert(
        `INSERT INTO shops (name, description, category, phone, icon, is_active)
         VALUES (?, ?, ?, ?, ?, ?)`,
        [name, description, category, phone, icon, isActive ? 1 : 0]
      );

      const s = await db.queryOne('SELECT * FROM shops WHERE id = ?', [id]);
      io.emit('catalog:updated', { type: 'shop_created' });
      res.status(201).json({
        shop: {
          id: Number(s.id),
          name: s.name,
          description: s.description,
          category: s.category,
          phone: s.phone,
          icon: s.icon,
          isActive: Boolean(Number(s.is_active)),
          createdAt: s.created_at,
          items: [],
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.put('/admin/shops/:id', async (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const category = String(req.body?.category || 'Restaurant').trim();
    const phone = String(req.body?.phone || '').trim();
    const icon = String(req.body?.icon || 'restaurant').trim();
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!name) return res.status(400).json({ error: 'Shop name is required' });

    try {
      const result = await db.execute(
        `UPDATE shops
         SET name = ?, description = ?, category = ?, phone = ?, icon = ?, is_active = ?
         WHERE id = ?`,
        [name, description, category, phone, icon, isActive ? 1 : 0, id]
      );

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Shop not found' });
      }
      const s = await db.queryOne('SELECT * FROM shops WHERE id = ?', [id]);
      io.emit('catalog:updated', { type: 'shop_updated' });
      res.json({
        shop: {
          id: Number(s.id),
          name: s.name,
          description: s.description,
          category: s.category,
          phone: s.phone,
          icon: s.icon,
          isActive: Boolean(Number(s.is_active)),
          createdAt: s.created_at,
        },
      });
    } catch (err) {
      return handleDbError(err, res);
    }
  });

  router.delete('/admin/shops/:id', async (req, res) => {
    const id = Number(req.params.id);
    const result = await db.execute('DELETE FROM shops WHERE id = ?', [id]);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Shop not found' });
    }
    io.emit('catalog:updated', { type: 'shop_deleted' });
    res.json({ ok: true });
  });

  router.post('/admin/shops/:shopId/items', async (req, res) => {
    const shopId = Number(req.params.shopId);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const isCustomPrice = Boolean(req.body?.isCustomPrice);
    const price = isCustomPrice ? 0 : Number(req.body?.price);
    const category = String(req.body?.category || 'Main').trim();
    const isAvailable = req.body?.isAvailable === undefined ? true : Boolean(req.body.isAvailable);

    if (!name) return res.status(400).json({ error: 'Item name is required' });
    if (!isCustomPrice && (Number.isNaN(price) || price < 0)) {
      return res.status(400).json({ error: 'Price must be a valid non-negative number' });
    }

    const shop = await db.queryOne('SELECT id FROM shops WHERE id = ?', [shopId]);
    if (!shop) return res.status(404).json({ error: 'Shop not found' });

    const id = await db.insert(
      `INSERT INTO items (shop_id, name, description, price, is_custom_price, category, is_available)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        shopId,
        name,
        description,
        Math.round(price * 100) / 100,
        isCustomPrice ? 1 : 0,
        category,
        isAvailable ? 1 : 0,
      ]
    );

    const item = await db.queryOne('SELECT * FROM items WHERE id = ?', [id]);
    io.emit('catalog:updated', { type: 'item_created', shopId });
    res.status(201).json({
      item: {
        id: Number(item.id),
        shopId: Number(item.shop_id),
        name: item.name,
        description: item.description,
        price: Number(item.price),
        isCustomPrice: Boolean(Number(item.is_custom_price)),
        category: item.category,
        isAvailable: Boolean(Number(item.is_available)),
        createdAt: item.created_at,
      },
    });
  });

  router.put('/admin/items/:id', async (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const isCustomPrice = Boolean(req.body?.isCustomPrice);
    const price = isCustomPrice ? 0 : Number(req.body?.price);
    const category = String(req.body?.category || 'Main').trim();
    const isAvailable = req.body?.isAvailable === undefined ? true : Boolean(req.body.isAvailable);

    if (!name) return res.status(400).json({ error: 'Item name is required' });
    if (!isCustomPrice && (Number.isNaN(price) || price < 0)) {
      return res.status(400).json({ error: 'Price must be a valid non-negative number' });
    }

    const result = await db.execute(
      `UPDATE items
       SET name = ?, description = ?, price = ?, is_custom_price = ?, category = ?, is_available = ?
       WHERE id = ?`,
      [
        name,
        description,
        Math.round(price * 100) / 100,
        isCustomPrice ? 1 : 0,
        category,
        isAvailable ? 1 : 0,
        id,
      ]
    );

    if (result.changes === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    const item = await db.queryOne('SELECT * FROM items WHERE id = ?', [id]);
    io.emit('catalog:updated', { type: 'item_updated', shopId: Number(item.shop_id) });
    res.json({
      item: {
        id: Number(item.id),
        shopId: Number(item.shop_id),
        name: item.name,
        description: item.description,
        price: Number(item.price),
        isCustomPrice: Boolean(Number(item.is_custom_price)),
        category: item.category,
        isAvailable: Boolean(Number(item.is_available)),
        createdAt: item.created_at,
      },
    });
  });

  router.delete('/admin/items/:id', async (req, res) => {
    const id = Number(req.params.id);
    const result = await db.execute('DELETE FROM items WHERE id = ?', [id]);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    io.emit('catalog:updated', { type: 'item_deleted' });
    res.json({ ok: true });
  });

  return router;
}

module.exports = { createAdminRouter };
