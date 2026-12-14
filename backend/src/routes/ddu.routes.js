const express = require('express');
const { nowIso } = require('../db');
const { hydrateOrders } = require('./orders.routes');
const { formatRound } = require('./rounds.routes');

async function buildRoundDashboard(db, roundId) {
  const roundRow = await db.queryOne(
    `SELECT r.*, u.full_name AS opened_by_name,
            (SELECT COUNT(*) FROM orders o WHERE o.round_id = r.id) AS order_count,
            (SELECT COALESCE(SUM(o.total_amount), 0) FROM orders o WHERE o.round_id = r.id) AS total_amount,
            (SELECT COALESCE(SUM(CASE WHEN o.is_paid = 1 THEN o.total_amount ELSE 0 END), 0)
             FROM orders o WHERE o.round_id = r.id) AS paid_amount
     FROM ordering_rounds r
     LEFT JOIN users u ON u.id = r.opened_by
     WHERE r.id = ?`,
    [roundId]
  );

  if (!roundRow) return null;

  const orderRows = await db.queryAll(
    `SELECT o.*, u.full_name AS user_full_name, u.username,
            r.title AS round_title, r.status AS round_status
     FROM orders o
     JOIN users u ON u.id = o.user_id
     JOIN ordering_rounds r ON r.id = o.round_id
     WHERE o.round_id = ?
     ORDER BY o.created_at DESC, o.id DESC`,
    [roundId]
  );

  const orders = await hydrateOrders(db, orderRows);

  const shopPhones = new Map();
  for (const s of await db.queryAll('SELECT name, phone, icon FROM shops')) {
    shopPhones.set(s.name, { phone: s.phone || '', icon: s.icon || 'restaurant' });
  }

  const progressMap = new Map();
  const progressRows = await db.queryAll(
    'SELECT shop_name, item_name, is_prepared FROM round_item_progress WHERE round_id = ?',
    [roundId]
  );
  for (const p of progressRows) {
    progressMap.set(`${p.shop_name}::${p.item_name}`, Boolean(Number(p.is_prepared)));
  }

  const itemAggMap = new Map();
  let totalItemsCount = 0;

  for (const order of orders) {
    for (const item of order.items) {
      totalItemsCount += item.quantity;
      const key = `${item.shopName}::${item.itemName}`;
      if (!itemAggMap.has(key)) {
        itemAggMap.set(key, {
          shopId: item.shopId,
          shopName: item.shopName,
          itemId: item.itemId,
          itemName: item.itemName,
          totalQuantity: 0,
          totalAmount: 0,
          unitPrice: item.unitPrice,
          isPrepared: progressMap.get(key) || false,
          breakdown: [],
        });
      }
      const agg = itemAggMap.get(key);
      agg.totalQuantity += item.quantity;
      agg.totalAmount = Math.round((agg.totalAmount + item.lineTotal) * 100) / 100;
      agg.breakdown.push({
        orderId: order.id,
        departmentName: order.departmentName,
        userName: order.userName,
        quantity: item.quantity,
        notes: item.notes || order.notes || '',
      });
    }
  }

  const allItems = Array.from(itemAggMap.values()).sort((a, b) => {
    if (b.totalQuantity !== a.totalQuantity) return b.totalQuantity - a.totalQuantity;
    return a.itemName.localeCompare(b.itemName);
  });

  const shopMap = new Map();
  for (const item of allItems) {
    if (!shopMap.has(item.shopName)) {
      const meta = shopPhones.get(item.shopName) || { phone: '', icon: 'restaurant' };
      shopMap.set(item.shopName, {
        shopId: item.shopId,
        shopName: item.shopName,
        shopPhone: meta.phone,
        shopIcon: meta.icon,
        totalQuantity: 0,
        totalAmount: 0,
        itemCount: 0,
        preparedCount: 0,
        items: [],
      });
    }
    const sg = shopMap.get(item.shopName);
    sg.totalQuantity += item.totalQuantity;
    sg.totalAmount = Math.round((sg.totalAmount + item.totalAmount) * 100) / 100;
    sg.itemCount += 1;
    if (item.isPrepared) sg.preparedCount += 1;
    sg.items.push(item);
  }

  const byShop = Array.from(shopMap.values()).sort((a, b) =>
    a.shopName.localeCompare(b.shopName)
  );

  const deptMap = new Map();
  for (const order of orders) {
    const deptKey = order.departmentId ? `id:${order.departmentId}` : `name:${order.departmentName}`;
    if (!deptMap.has(deptKey)) {
      deptMap.set(deptKey, {
        departmentId: order.departmentId,
        departmentName: order.departmentName,
        totalOrders: 0,
        totalAmount: 0,
        paidAmount: 0,
        unpaidAmount: 0,
        usersMap: new Map(),
      });
    }

    const dept = deptMap.get(deptKey);
    dept.totalOrders += 1;
    dept.totalAmount = Math.round((dept.totalAmount + order.totalAmount) * 100) / 100;
    if (order.isPaid) {
      dept.paidAmount = Math.round((dept.paidAmount + order.totalAmount) * 100) / 100;
    } else {
      dept.unpaidAmount = Math.round((dept.unpaidAmount + order.totalAmount) * 100) / 100;
    }

    if (!dept.usersMap.has(order.userId)) {
      dept.usersMap.set(order.userId, {
        userId: order.userId,
        fullName: order.userName,
        username: order.username,
        totalAmount: 0,
        paidAmount: 0,
        unpaidAmount: 0,
        orderCount: 0,
        isPaid: true,
        orders: [],
      });
    }

    const userEntry = dept.usersMap.get(order.userId);
    userEntry.orderCount += 1;
    userEntry.totalAmount = Math.round((userEntry.totalAmount + order.totalAmount) * 100) / 100;
    if (order.isPaid) {
      userEntry.paidAmount = Math.round((userEntry.paidAmount + order.totalAmount) * 100) / 100;
    } else {
      userEntry.unpaidAmount = Math.round((userEntry.unpaidAmount + order.totalAmount) * 100) / 100;
      userEntry.isPaid = false;
    }
    userEntry.orders.push(order);
  }

  const departments = Array.from(deptMap.values())
    .map((dept) => {
      const users = Array.from(dept.usersMap.values()).sort((a, b) =>
        a.fullName.localeCompare(b.fullName)
      );
      const totalUsers = users.length;
      const paidUsers = users.filter((u) => u.isPaid).length;
      const unpaidUsers = totalUsers - paidUsers;
      const paymentStatus =
        totalUsers > 0 && unpaidUsers === 0 ? 'full_paid' : 'not_full_paid';

      return {
        departmentId: dept.departmentId,
        departmentName: dept.departmentName,
        totalUsers,
        paidUsers,
        unpaidUsers,
        totalOrders: dept.totalOrders,
        totalAmount: dept.totalAmount,
        paidAmount: dept.paidAmount,
        unpaidAmount: dept.unpaidAmount,
        paymentStatus,
        users,
      };
    })
    .sort((a, b) => a.departmentName.localeCompare(b.departmentName));

  const totalAmount =
    Math.round(orders.reduce((sum, o) => sum + o.totalAmount, 0) * 100) / 100;
  const paidAmount =
    Math.round(
      orders.reduce((sum, o) => sum + (o.isPaid ? o.totalAmount : 0), 0) * 100
    ) / 100;
  const unpaidAmount = Math.round((totalAmount - paidAmount) * 100) / 100;
  const fullPaidDepartments = departments.filter(
    (d) => d.paymentStatus === 'full_paid'
  ).length;

  return {
    round: formatRound(roundRow),
    totals: {
      totalOrders: orders.length,
      totalItems: totalItemsCount,
      totalAmount,
      paidAmount,
      unpaidAmount,
      departmentCount: departments.length,
      fullPaidDepartments,
      notFullPaidDepartments: departments.length - fullPaidDepartments,
    },
    itemsSummary: {
      allItems,
      byShop,
    },
    departments,
    orders,
  };
}

function createDduRouter(db, io, { authenticate, requireRole }) {
  const router = express.Router();
  router.use('/ddu', authenticate, requireRole('ddu', 'admin'));

  router.get('/ddu/rounds/:roundId/overview', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const data = await buildRoundDashboard(db, roundId);
    if (!data) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }
    res.json(data);
  });

  router.get('/ddu/rounds/:roundId/items-summary', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const data = await buildRoundDashboard(db, roundId);
    if (!data) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }
    res.json({
      round: data.round,
      totals: data.totals,
      ...data.itemsSummary,
    });
  });

  router.get('/ddu/rounds/:roundId/departments', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const data = await buildRoundDashboard(db, roundId);
    if (!data) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }
    res.json({
      round: data.round,
      totals: data.totals,
      departments: data.departments,
    });
  });

  router.patch('/ddu/rounds/:roundId/items-progress', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const shopName = String(req.body?.shopName || '').trim();
    const itemName = String(req.body?.itemName || '').trim();
    const isPrepared = Boolean(req.body?.isPrepared);

    if (!shopName || !itemName) {
      return res.status(400).json({ error: 'shopName and itemName are required' });
    }

    const roundExists = await db.queryOne(
      'SELECT id FROM ordering_rounds WHERE id = ?',
      [roundId]
    );
    if (!roundExists) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }

    await db.execute(
      `INSERT INTO round_item_progress (round_id, shop_name, item_name, is_prepared)
       VALUES (?, ?, ?, ?)
       ON CONFLICT (round_id, shop_name, item_name)
       DO UPDATE SET is_prepared = excluded.is_prepared`,
      [roundId, shopName, itemName, isPrepared ? 1 : 0]
    );

    io.to('ddu_feed').emit('round:progress_updated', {
      roundId,
      shopName,
      itemName,
      isPrepared,
    });

    res.json({ ok: true, roundId, shopName, itemName, isPrepared });
  });

  router.patch('/ddu/rounds/:roundId/users/:userId/payment', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const userId = Number(req.params.userId);
    const isPaid = Boolean(req.body?.isPaid);

    const existing = await db.queryOne(
      'SELECT COUNT(*) AS cnt FROM orders WHERE round_id = ? AND user_id = ?',
      [roundId, userId]
    );

    if (!existing || Number(existing.cnt) === 0) {
      return res.status(404).json({ error: 'No orders found for this user in this round' });
    }

    if (isPaid) {
      await db.execute(
        `UPDATE orders
         SET is_paid = 1, paid_at = ?, paid_marked_by = ?
         WHERE round_id = ? AND user_id = ?`,
        [nowIso(), req.user.id, roundId, userId]
      );
    } else {
      await db.execute(
        `UPDATE orders
         SET is_paid = 0, paid_at = NULL, paid_marked_by = NULL
         WHERE round_id = ? AND user_id = ?`,
        [roundId, userId]
      );
    }

    io.to('ddu_feed').emit('payment:updated', { roundId, userId, isPaid });
    io.to(`user:${userId}`).emit('payment:updated', { roundId, userId, isPaid });

    res.json({ ok: true, roundId, userId, isPaid });
  });

  router.post('/ddu/rounds/:roundId/department-payment', async (req, res) => {
    const roundId = Number(req.params.roundId);
    const departmentId = req.body?.departmentId ? Number(req.body.departmentId) : null;
    const departmentName = String(req.body?.departmentName || '').trim();
    const isPaid = Boolean(req.body?.isPaid);

    let affectedUsers = [];
    const now = nowIso();
    if (departmentId) {
      affectedUsers = await db.queryAll(
        'SELECT DISTINCT user_id FROM orders WHERE round_id = ? AND department_id = ?',
        [roundId, departmentId]
      );
      if (isPaid) {
        await db.execute(
          `UPDATE orders
           SET is_paid = 1, paid_at = ?, paid_marked_by = ?
           WHERE round_id = ? AND department_id = ?`,
          [now, req.user.id, roundId, departmentId]
        );
      } else {
        await db.execute(
          `UPDATE orders
           SET is_paid = 0, paid_at = NULL, paid_marked_by = NULL
           WHERE round_id = ? AND department_id = ?`,
          [roundId, departmentId]
        );
      }
    } else if (departmentName) {
      affectedUsers = await db.queryAll(
        'SELECT DISTINCT user_id FROM orders WHERE round_id = ? AND department_name_snapshot = ?',
        [roundId, departmentName]
      );
      if (isPaid) {
        await db.execute(
          `UPDATE orders
           SET is_paid = 1, paid_at = ?, paid_marked_by = ?
           WHERE round_id = ? AND department_name_snapshot = ?`,
          [now, req.user.id, roundId, departmentName]
        );
      } else {
        await db.execute(
          `UPDATE orders
           SET is_paid = 0, paid_at = NULL, paid_marked_by = NULL
           WHERE round_id = ? AND department_name_snapshot = ?`,
          [roundId, departmentName]
        );
      }
    } else {
      return res.status(400).json({ error: 'departmentId or departmentName is required' });
    }

    io.to('ddu_feed').emit('payment:updated', {
      roundId,
      departmentId,
      departmentName,
      isPaid,
    });
    for (const row of affectedUsers) {
      io.to(`user:${Number(row.user_id)}`).emit('payment:updated', {
        roundId,
        userId: Number(row.user_id),
        isPaid,
      });
    }

    res.json({ ok: true, roundId, departmentId, departmentName, isPaid });
  });

  router.patch('/ddu/orders/:orderId/payment', async (req, res) => {
    const orderId = Number(req.params.orderId);
    const isPaid = Boolean(req.body?.isPaid);

    const order = await db.queryOne(
      'SELECT id, round_id, user_id FROM orders WHERE id = ?',
      [orderId]
    );
    if (!order) {
      return res.status(404).json({ error: 'Order not found' });
    }

    if (isPaid) {
      await db.execute(
        'UPDATE orders SET is_paid = 1, paid_at = ?, paid_marked_by = ? WHERE id = ?',
        [nowIso(), req.user.id, orderId]
      );
    } else {
      await db.execute(
        'UPDATE orders SET is_paid = 0, paid_at = NULL, paid_marked_by = NULL WHERE id = ?',
        [orderId]
      );
    }

    const payload = {
      roundId: Number(order.round_id),
      orderId,
      userId: Number(order.user_id),
      isPaid,
    };
    io.to('ddu_feed').emit('payment:updated', payload);
    io.to(`user:${Number(order.user_id)}`).emit('payment:updated', payload);

    res.json({ ok: true, ...payload });
  });

  router.get('/ddu/notifications', async (_req, res) => {
    const rows = await db.queryAll(
      "SELECT * FROM notifications WHERE target_audience = 'ddu' ORDER BY id DESC LIMIT 50"
    );
    const unread = await db.queryOne(
      "SELECT COUNT(*) AS cnt FROM notifications WHERE target_audience = 'ddu' AND is_read = 0"
    );

    res.json({
      unreadCount: Number(unread.cnt),
      notifications: rows.map((n) => ({
        id: Number(n.id),
        roundId: n.round_id ? Number(n.round_id) : null,
        orderId: n.order_id ? Number(n.order_id) : null,
        title: n.title,
        body: n.body,
        isRead: Boolean(Number(n.is_read)),
        createdAt: n.created_at,
      })),
    });
  });

  router.patch('/ddu/notifications/read-all', async (_req, res) => {
    await db.execute(
      "UPDATE notifications SET is_read = 1 WHERE target_audience = 'ddu' AND is_read = 0"
    );
    res.json({ ok: true });
  });

  router.patch('/ddu/notifications/:id/read', async (req, res) => {
    const id = Number(req.params.id);
    await db.execute('UPDATE notifications SET is_read = 1 WHERE id = ?', [id]);
    res.json({ ok: true });
  });

  return router;
}

module.exports = { createDduRouter, buildRoundDashboard };
