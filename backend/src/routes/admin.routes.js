const express = require('express');
const { hashPassword } = require('../auth');
const { getSettings } = require('../db');

function handleSqliteError(err, res) {
  const msg = String(err?.message || '');
  if (msg.includes('UNIQUE constraint failed')) {
    return res.status(409).json({ error: 'A record with that name or username already exists' });
  }
  return res.status(500).json({ error: msg || 'Database error' });
}

function createAdminRouter(db, io, { authenticate, requireRole }) {
  const router = express.Router();
  router.use('/admin', authenticate, requireRole('admin'));

  // Overview stats
  router.get('/admin/stats', (_req, res) => {
    const stats = {
      departments: Number(db.prepare('SELECT COUNT(*) AS c FROM departments').get().c),
      users: Number(db.prepare('SELECT COUNT(*) AS c FROM users').get().c),
      shops: Number(db.prepare('SELECT COUNT(*) AS c FROM shops').get().c),
      items: Number(db.prepare('SELECT COUNT(*) AS c FROM items').get().c),
      rounds: Number(db.prepare('SELECT COUNT(*) AS c FROM ordering_rounds').get().c),
      orders: Number(db.prepare('SELECT COUNT(*) AS c FROM orders').get().c),
    };
    res.json({ stats, settings: getSettings(db) });
  });

  // --- SETTINGS ---
  router.get('/admin/settings', (_req, res) => {
    res.json({ settings: getSettings(db) });
  });

  router.put('/admin/settings', (req, res) => {
    const appName = String(req.body?.appName || '').trim();
    const currency = String(req.body?.currency || '').trim();
    if (!appName || !currency) {
      return res.status(400).json({ error: 'appName and currency are required' });
    }
    const upsert = db.prepare(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value = excluded.value'
    );
    upsert.run('app_name', appName);
    upsert.run('currency', currency);
    const settings = getSettings(db);
    io.emit('catalog:updated', { type: 'settings', settings });
    res.json({ settings });
  });

  // --- DEPARTMENTS ---
  router.get('/admin/departments', (_req, res) => {
    const rows = db
      .prepare(
        `SELECT d.*, (SELECT COUNT(*) FROM users u WHERE u.department_id = d.id) AS user_count
         FROM departments d
         ORDER BY d.name ASC`
      )
      .all();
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

  router.post('/admin/departments', (req, res) => {
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    if (!name) return res.status(400).json({ error: 'Department name is required' });

    try {
      const result = db
        .prepare('INSERT INTO departments (name, description) VALUES (?, ?)')
        .run(name, description);
      const id = Number(result.lastInsertRowid);
      const dept = db.prepare('SELECT * FROM departments WHERE id = ?').get(id);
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
      return handleSqliteError(err, res);
    }
  });

  router.put('/admin/departments/:id', (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    if (!name) return res.status(400).json({ error: 'Department name is required' });

    try {
      const result = db
        .prepare('UPDATE departments SET name = ?, description = ? WHERE id = ?')
        .run(name, description, id);
      if (result.changes === 0) {
        return res.status(404).json({ error: 'Department not found' });
      }
      const dept = db
        .prepare(
          `SELECT d.*, (SELECT COUNT(*) FROM users u WHERE u.department_id = d.id) AS user_count
           FROM departments d WHERE d.id = ?`
        )
        .get(id);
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
      return handleSqliteError(err, res);
    }
  });

  router.delete('/admin/departments/:id', (req, res) => {
    const id = Number(req.params.id);
    const result = db.prepare('DELETE FROM departments WHERE id = ?').run(id);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Department not found' });
    }
    res.json({ ok: true });
  });

  // --- USERS ---
  router.get('/admin/users', (_req, res) => {
    const rows = db
      .prepare(
        `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
                d.name AS department_name
         FROM users u
         LEFT JOIN departments d ON d.id = u.department_id
         ORDER BY u.role ASC, u.full_name ASC`
      )
      .all();

    res.json({
      users: rows.map((u) => ({
        id: Number(u.id),
        username: u.username,
        fullName: u.full_name,
        role: u.role,
        departmentId: u.department_id ? Number(u.department_id) : null,
        departmentName: u.department_name || null,
        isActive: Boolean(u.is_active),
        createdAt: u.created_at,
      })),
    });
  });

  router.post('/admin/users', (req, res) => {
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
      const result = db
        .prepare(
          `INSERT INTO users (username, full_name, password_hash, role, department_id, is_active)
           VALUES (?, ?, ?, ?, ?, ?)`
        )
        .run(username, fullName, hashPassword(password), role, departmentId, isActive ? 1 : 0);

      const id = Number(result.lastInsertRowid);
      const u = db
        .prepare(
          `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
                  d.name AS department_name
           FROM users u LEFT JOIN departments d ON d.id = u.department_id
           WHERE u.id = ?`
        )
        .get(id);

      res.status(201).json({
        user: {
          id: Number(u.id),
          username: u.username,
          fullName: u.full_name,
          role: u.role,
          departmentId: u.department_id ? Number(u.department_id) : null,
          departmentName: u.department_name || null,
          isActive: Boolean(u.is_active),
          createdAt: u.created_at,
        },
      });
    } catch (err) {
      return handleSqliteError(err, res);
    }
  });

  router.put('/admin/users/:id', (req, res) => {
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
      const result = db
        .prepare(
          `UPDATE users
           SET username = ?, full_name = ?, role = ?, department_id = ?, is_active = ?
           WHERE id = ?`
        )
        .run(username, fullName, role, departmentId, isActive ? 1 : 0, id);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'User not found' });
      }

      const u = db
        .prepare(
          `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active, u.created_at,
                  d.name AS department_name
           FROM users u LEFT JOIN departments d ON d.id = u.department_id
           WHERE u.id = ?`
        )
        .get(id);

      res.json({
        user: {
          id: Number(u.id),
          username: u.username,
          fullName: u.full_name,
          role: u.role,
          departmentId: u.department_id ? Number(u.department_id) : null,
          departmentName: u.department_name || null,
          isActive: Boolean(u.is_active),
          createdAt: u.created_at,
        },
      });
    } catch (err) {
      return handleSqliteError(err, res);
    }
  });

  router.patch('/admin/users/:id/password', (req, res) => {
    const id = Number(req.params.id);
    const password = String(req.body?.password || '');
    if (password.length < 4) {
      return res.status(400).json({ error: 'Password must be at least 4 characters' });
    }

    const result = db
      .prepare('UPDATE users SET password_hash = ? WHERE id = ?')
      .run(hashPassword(password), id);

    if (result.changes === 0) {
      return res.status(404).json({ error: 'User not found' });
    }

    res.json({ ok: true });
  });

  router.delete('/admin/users/:id', (req, res) => {
    const id = Number(req.params.id);
    if (id === req.user.id) {
      return res.status(400).json({ error: 'You cannot delete your own admin account' });
    }
    const result = db.prepare('DELETE FROM users WHERE id = ?').run(id);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'User not found' });
    }
    res.json({ ok: true });
  });

  // --- SHOPS & ITEMS ---
  router.get('/admin/shops', (_req, res) => {
    const shops = db
      .prepare('SELECT * FROM shops ORDER BY name ASC')
      .all()
      .map((s) => ({
        id: Number(s.id),
        name: s.name,
        description: s.description,
        category: s.category,
        phone: s.phone,
        icon: s.icon,
        isActive: Boolean(s.is_active),
        createdAt: s.created_at,
        items: [],
      }));

    const items = db
      .prepare('SELECT * FROM items ORDER BY category ASC, name ASC')
      .all();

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
          category: i.category,
          isAvailable: Boolean(i.is_available),
          createdAt: i.created_at,
        });
      }
    }

    res.json({ shops });
  });

  router.post('/admin/shops', (req, res) => {
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const category = String(req.body?.category || 'Restaurant').trim();
    const phone = String(req.body?.phone || '').trim();
    const icon = String(req.body?.icon || 'restaurant').trim();
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!name) return res.status(400).json({ error: 'Shop name is required' });

    try {
      const result = db
        .prepare(
          `INSERT INTO shops (name, description, category, phone, icon, is_active)
           VALUES (?, ?, ?, ?, ?, ?)`
        )
        .run(name, description, category, phone, icon, isActive ? 1 : 0);

      const s = db.prepare('SELECT * FROM shops WHERE id = ?').get(Number(result.lastInsertRowid));
      io.emit('catalog:updated', { type: 'shop_created' });
      res.status(201).json({
        shop: {
          id: Number(s.id),
          name: s.name,
          description: s.description,
          category: s.category,
          phone: s.phone,
          icon: s.icon,
          isActive: Boolean(s.is_active),
          createdAt: s.created_at,
          items: [],
        },
      });
    } catch (err) {
      return handleSqliteError(err, res);
    }
  });

  router.put('/admin/shops/:id', (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const category = String(req.body?.category || 'Restaurant').trim();
    const phone = String(req.body?.phone || '').trim();
    const icon = String(req.body?.icon || 'restaurant').trim();
    const isActive = req.body?.isActive === undefined ? true : Boolean(req.body.isActive);

    if (!name) return res.status(400).json({ error: 'Shop name is required' });

    try {
      const result = db
        .prepare(
          `UPDATE shops
           SET name = ?, description = ?, category = ?, phone = ?, icon = ?, is_active = ?
           WHERE id = ?`
        )
        .run(name, description, category, phone, icon, isActive ? 1 : 0, id);

      if (result.changes === 0) {
        return res.status(404).json({ error: 'Shop not found' });
      }
      const s = db.prepare('SELECT * FROM shops WHERE id = ?').get(id);
      io.emit('catalog:updated', { type: 'shop_updated' });
      res.json({
        shop: {
          id: Number(s.id),
          name: s.name,
          description: s.description,
          category: s.category,
          phone: s.phone,
          icon: s.icon,
          isActive: Boolean(s.is_active),
          createdAt: s.created_at,
        },
      });
    } catch (err) {
      return handleSqliteError(err, res);
    }
  });

  router.delete('/admin/shops/:id', (req, res) => {
    const id = Number(req.params.id);
    const result = db.prepare('DELETE FROM shops WHERE id = ?').run(id);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Shop not found' });
    }
    io.emit('catalog:updated', { type: 'shop_deleted' });
    res.json({ ok: true });
  });

  router.post('/admin/shops/:shopId/items', (req, res) => {
    const shopId = Number(req.params.shopId);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const price = Number(req.body?.price);
    const category = String(req.body?.category || 'Main').trim();
    const isAvailable = req.body?.isAvailable === undefined ? true : Boolean(req.body.isAvailable);

    if (!name) return res.status(400).json({ error: 'Item name is required' });
    if (Number.isNaN(price) || price < 0) {
      return res.status(400).json({ error: 'Price must be a valid non-negative number' });
    }

    const shop = db.prepare('SELECT id FROM shops WHERE id = ?').get(shopId);
    if (!shop) return res.status(404).json({ error: 'Shop not found' });

    const result = db
      .prepare(
        `INSERT INTO items (shop_id, name, description, price, category, is_available)
         VALUES (?, ?, ?, ?, ?, ?)`
      )
      .run(shopId, name, description, Math.round(price * 100) / 100, category, isAvailable ? 1 : 0);

    const item = db.prepare('SELECT * FROM items WHERE id = ?').get(Number(result.lastInsertRowid));
    io.emit('catalog:updated', { type: 'item_created', shopId });
    res.status(201).json({
      item: {
        id: Number(item.id),
        shopId: Number(item.shop_id),
        name: item.name,
        description: item.description,
        price: Number(item.price),
        category: item.category,
        isAvailable: Boolean(item.is_available),
        createdAt: item.created_at,
      },
    });
  });

  router.put('/admin/items/:id', (req, res) => {
    const id = Number(req.params.id);
    const name = String(req.body?.name || '').trim();
    const description = String(req.body?.description || '').trim();
    const price = Number(req.body?.price);
    const category = String(req.body?.category || 'Main').trim();
    const isAvailable = req.body?.isAvailable === undefined ? true : Boolean(req.body.isAvailable);

    if (!name) return res.status(400).json({ error: 'Item name is required' });
    if (Number.isNaN(price) || price < 0) {
      return res.status(400).json({ error: 'Price must be a valid non-negative number' });
    }

    const result = db
      .prepare(
        `UPDATE items
         SET name = ?, description = ?, price = ?, category = ?, is_available = ?
         WHERE id = ?`
      )
      .run(name, description, Math.round(price * 100) / 100, category, isAvailable ? 1 : 0, id);

    if (result.changes === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    const item = db.prepare('SELECT * FROM items WHERE id = ?').get(id);
    io.emit('catalog:updated', { type: 'item_updated', shopId: Number(item.shop_id) });
    res.json({
      item: {
        id: Number(item.id),
        shopId: Number(item.shop_id),
        name: item.name,
        description: item.description,
        price: Number(item.price),
        category: item.category,
        isAvailable: Boolean(item.is_available),
        createdAt: item.created_at,
      },
    });
  });

  router.delete('/admin/items/:id', (req, res) => {
    const id = Number(req.params.id);
    const result = db.prepare('DELETE FROM items WHERE id = ?').run(id);
    if (result.changes === 0) {
      return res.status(404).json({ error: 'Item not found' });
    }
    io.emit('catalog:updated', { type: 'item_deleted' });
    res.json({ ok: true });
  });

  return router;
}

module.exports = { createAdminRouter };
