const express = require('express');
const { runInTransaction, getSettings } = require('../db');

function hydrateOrders(db, orderRows) {
  if (!orderRows.length) return [];

  const orderIds = orderRows.map((o) => Number(o.id));
  const placeholders = orderIds.map(() => '?').join(',');
  const itemRows = db
    .prepare(
      `SELECT id, order_id, shop_id, shop_name_snapshot, item_id, item_name_snapshot,
              unit_price, quantity, line_total, notes
       FROM order_items
       WHERE order_id IN (${placeholders})
       ORDER BY shop_name_snapshot ASC, item_name_snapshot ASC`
    )
    .all(...orderIds);

  const itemsByOrder = new Map();
  for (const row of itemRows) {
    const oid = Number(row.order_id);
    if (!itemsByOrder.has(oid)) itemsByOrder.set(oid, []);
    itemsByOrder.get(oid).push({
      id: Number(row.id),
      orderId: oid,
      shopId: row.shop_id ? Number(row.shop_id) : null,
      shopName: row.shop_name_snapshot,
      itemId: row.item_id ? Number(row.item_id) : null,
      itemName: row.item_name_snapshot,
      unitPrice: Number(row.unit_price),
      quantity: Number(row.quantity),
      lineTotal: Number(row.line_total),
      notes: row.notes || '',
    });
  }

  return orderRows.map((o) => ({
    id: Number(o.id),
    roundId: Number(o.round_id),
    roundTitle: o.round_title || undefined,
    roundStatus: o.round_status || undefined,
    userId: Number(o.user_id),
    userName: o.user_full_name || undefined,
    username: o.username || undefined,
    departmentId: o.department_id ? Number(o.department_id) : null,
    departmentName: o.department_name_snapshot,
    totalAmount: Number(o.total_amount),
    isPaid: Boolean(o.is_paid),
    paidAt: o.paid_at || null,
    notes: o.notes || '',
    createdAt: o.created_at,
    items: itemsByOrder.get(Number(o.id)) || [],
  }));
}

function createOrdersRouter(db, io, { authenticate }) {
  const router = express.Router();

  router.post('/orders', authenticate, (req, res) => {
    const rawItems = Array.isArray(req.body?.items) ? req.body.items : [];
    const orderNotes = String(req.body?.notes || '').trim();

    if (!rawItems.length) {
      return res.status(400).json({ error: 'Your cart is empty. Add at least one item.' });
    }

    const openRound = db
      .prepare("SELECT id, title FROM ordering_rounds WHERE status = 'open' ORDER BY id DESC LIMIT 1")
      .get();

    if (!openRound) {
      return res.status(400).json({
        error: 'Ordering is currently closed. Please wait for the Delivery Department to open a new round.',
      });
    }

    // Merge duplicate itemId entries cleanly
    const mergedMap = new Map();
    for (const entry of rawItems) {
      const itemId = Number(entry?.itemId);
      const quantity = Number(entry?.quantity);
      const itemNotes = String(entry?.notes || '').trim();

      if (!Number.isInteger(itemId) || itemId <= 0) {
        return res.status(400).json({ error: 'Invalid item ID in order' });
      }
      if (!Number.isInteger(quantity) || quantity <= 0 || quantity > 999) {
        return res.status(400).json({ error: 'Item quantity must be between 1 and 999' });
      }

      if (mergedMap.has(itemId)) {
        const prev = mergedMap.get(itemId);
        prev.quantity += quantity;
        if (itemNotes) {
          prev.notes = prev.notes ? `${prev.notes}; ${itemNotes}` : itemNotes;
        }
      } else {
        mergedMap.set(itemId, { itemId, quantity, notes: itemNotes });
      }
    }

    const validatedLines = [];
    for (const entry of mergedMap.values()) {
      const item = db
        .prepare(
          `SELECT i.id, i.name, i.price, i.is_available, s.id AS shop_id, s.name AS shop_name, s.is_active AS shop_active
           FROM items i
           JOIN shops s ON s.id = i.shop_id
           WHERE i.id = ?`
        )
        .get(entry.itemId);

      if (!item || !item.is_available || !item.shop_active) {
        return res.status(400).json({
          error: `One or more selected items are no longer available (item #${entry.itemId})`,
        });
      }

      const unitPrice = Number(item.price);
      const lineTotal = Math.round(unitPrice * entry.quantity * 100) / 100;
      validatedLines.push({
        shopId: Number(item.shop_id),
        shopName: item.shop_name,
        itemId: Number(item.id),
        itemName: item.name,
        unitPrice,
        quantity: entry.quantity,
        lineTotal,
        notes: entry.notes,
      });
    }

    const totalAmount =
      Math.round(validatedLines.reduce((sum, l) => sum + l.lineTotal, 0) * 100) / 100;
    const totalCount = validatedLines.reduce((sum, l) => sum + l.quantity, 0);
    const deptName = req.user.departmentName || 'General';
    const settings = getSettings(db);

    const { orderId, notification } = runInTransaction(db, () => {
      const orderResult = db
        .prepare(
          `INSERT INTO orders (round_id, user_id, department_id, department_name_snapshot, total_amount, notes)
           VALUES (?, ?, ?, ?, ?, ?)`
        )
        .run(
          Number(openRound.id),
          req.user.id,
          req.user.departmentId,
          deptName,
          totalAmount,
          orderNotes
        );
      const createdOrderId = Number(orderResult.lastInsertRowid);

      const insItem = db.prepare(
        `INSERT INTO order_items
         (order_id, shop_id, shop_name_snapshot, item_id, item_name_snapshot, unit_price, quantity, line_total, notes)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
      );
      for (const line of validatedLines) {
        insItem.run(
          createdOrderId,
          line.shopId,
          line.shopName,
          line.itemId,
          line.itemName,
          line.unitPrice,
          line.quantity,
          line.lineTotal,
          line.notes
        );
      }

      const itemSummaryText = validatedLines
        .slice(0, 3)
        .map((l) => `${l.quantity}x ${l.itemName}`)
        .join(', ');
      const extraText =
        validatedLines.length > 3 ? ` +${validatedLines.length - 3} more` : '';
      const notifTitle = `New Order from ${req.user.fullName} (${deptName})`;
      const notifBody = `${totalCount} item${totalCount > 1 ? 's' : ''}: ${itemSummaryText}${extraText} — ${settings.currency}${totalAmount.toFixed(2)}`;

      const notifRes = db
        .prepare(
          `INSERT INTO notifications (round_id, order_id, title, body)
           VALUES (?, ?, ?, ?)`
        )
        .run(Number(openRound.id), createdOrderId, notifTitle, notifBody);

      const notifRow = db
        .prepare('SELECT * FROM notifications WHERE id = ?')
        .get(Number(notifRes.lastInsertRowid));

      return {
        orderId: createdOrderId,
        notification: {
          id: Number(notifRow.id),
          roundId: Number(notifRow.round_id),
          orderId: Number(notifRow.order_id),
          title: notifRow.title,
          body: notifRow.body,
          isRead: Boolean(notifRow.is_read),
          createdAt: notifRow.created_at,
        },
      };
    });

    const createdRow = db
      .prepare(
        `SELECT o.*, u.full_name AS user_full_name, u.username,
                r.title AS round_title, r.status AS round_status
         FROM orders o
         JOIN users u ON u.id = o.user_id
         JOIN ordering_rounds r ON r.id = o.round_id
         WHERE o.id = ?`
      )
      .get(orderId);

    const [order] = hydrateOrders(db, [createdRow]);

    // Real-time push to Delivery Department Users & Admins!
    io.to('ddu_feed').emit('order:new', {
      order,
      notification,
    });
    io.to(`user:${req.user.id}`).emit('order:created', { order });

    res.status(201).json({ order });
  });

  router.get('/orders/mine', authenticate, (req, res) => {
    const roundId = req.query.roundId ? Number(req.query.roundId) : null;
    const rows = roundId
      ? db
          .prepare(
            `SELECT o.*, u.full_name AS user_full_name, u.username,
                    r.title AS round_title, r.status AS round_status
             FROM orders o
             JOIN users u ON u.id = o.user_id
             JOIN ordering_rounds r ON r.id = o.round_id
             WHERE o.user_id = ? AND o.round_id = ?
             ORDER BY o.created_at DESC, o.id DESC`
          )
          .all(req.user.id, roundId)
      : db
          .prepare(
            `SELECT o.*, u.full_name AS user_full_name, u.username,
                    r.title AS round_title, r.status AS round_status
             FROM orders o
             JOIN users u ON u.id = o.user_id
             JOIN ordering_rounds r ON r.id = o.round_id
             WHERE o.user_id = ?
             ORDER BY o.created_at DESC, o.id DESC
             LIMIT 100`
          )
          .all(req.user.id);

    res.json({
      orders: hydrateOrders(db, rows),
    });
  });

  return router;
}

module.exports = { createOrdersRouter, hydrateOrders };
