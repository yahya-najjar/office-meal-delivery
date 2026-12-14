const express = require('express');
const { nowIso } = require('../db');

function formatRound(row) {
  if (!row) return null;
  return {
    id: Number(row.id),
    title: row.title,
    status: row.status,
    openedBy: row.opened_by ? Number(row.opened_by) : null,
    openedByName: row.opened_by_name || null,
    openedAt: row.opened_at,
    closedAt: row.closed_at || null,
    completedAt: row.completed_at || null,
    notes: row.notes || '',
    orderCount: row.order_count !== undefined ? Number(row.order_count) : 0,
    totalAmount: row.total_amount !== undefined ? Number(row.total_amount) : 0,
    paidAmount: row.paid_amount !== undefined ? Number(row.paid_amount) : 0,
  };
}

async function createRoundAnnouncement(db, round, action) {
  let title;
  let body;

  if (action === 'opened') {
    title = `بدأت جولة طلب جديدة: ${round.title}`;
    body = round.notes
      ? `${round.notes} — يمكنك الآن اختيار وجبتك وإرسال طلبك`
      : 'يمكنك الآن تصفح المتاجر وإرسال طلبك لقسم التوصيل';
  } else if (action === 'open') {
    title = `تم إعادة فتح جولة الطلب: ${round.title}`;
    body = 'يمكنك الآن إرسال طلبك من المتاجر المتاحة';
  } else if (action === 'closed') {
    title = `تم إغلاق جولة الطلب: ${round.title}`;
    body = 'قسم التوصيل في طريقه لتجهيز وشراء الطلبات من المتاجر';
  } else if (action === 'completed') {
    title = `وصلت الطلبات: ${round.title}`;
    body = 'اكتملت جولة التوصيل بنجاح';
  } else {
    return null;
  }

  const now = nowIso();
  const notifId = await db.insert(
    `INSERT INTO notifications (round_id, order_id, target_audience, title, body, created_at)
     VALUES (?, NULL, 'all', ?, ?, ?)`,
    [round.id, title, body, now]
  );

  return {
    id: notifId,
    roundId: round.id,
    orderId: null,
    title,
    body,
    isRead: false,
    createdAt: now,
  };
}

function createRoundsRouter(db, io, { authenticate, requireRole }) {
  const router = express.Router();

  const roundSummaryQuery = `
    SELECT r.*, u.full_name AS opened_by_name,
           (SELECT COUNT(*) FROM orders o WHERE o.round_id = r.id) AS order_count,
           (SELECT COALESCE(SUM(o.total_amount), 0) FROM orders o WHERE o.round_id = r.id) AS total_amount,
           (SELECT COALESCE(SUM(CASE WHEN o.is_paid = 1 THEN o.total_amount ELSE 0 END), 0)
            FROM orders o WHERE o.round_id = r.id) AS paid_amount
    FROM ordering_rounds r
    LEFT JOIN users u ON u.id = r.opened_by
  `;

  router.get('/notifications/feed', authenticate, async (_req, res) => {
    const rows = await db.queryAll(
      `SELECT * FROM notifications
       WHERE target_audience = 'all'
       ORDER BY id DESC
       LIMIT 30`
    );
    res.json({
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

  router.get('/rounds/active', authenticate, async (_req, res) => {
    const openRound = await db.queryOne(
      `${roundSummaryQuery} WHERE r.status = 'open' ORDER BY r.id DESC LIMIT 1`
    );

    const latestRound = openRound
      ? openRound
      : await db.queryOne(`${roundSummaryQuery} ORDER BY r.id DESC LIMIT 1`);

    res.json({
      activeRound: formatRound(openRound),
      latestRound: formatRound(latestRound),
    });
  });

  router.get('/rounds', authenticate, async (_req, res) => {
    const rows = await db.queryAll(`${roundSummaryQuery} ORDER BY r.id DESC LIMIT 50`);
    res.json({
      rounds: rows.map(formatRound),
    });
  });

  router.post('/rounds', authenticate, requireRole('ddu', 'admin'), async (req, res) => {
    const title = String(req.body?.title || '').trim();
    const notes = String(req.body?.notes || '').trim();
    const closeExisting = Boolean(req.body?.closeExisting);

    if (!title) {
      return res.status(400).json({ error: 'Round title is required' });
    }

    const existingOpen = await db.queryOne(
      "SELECT id, title FROM ordering_rounds WHERE status = 'open' LIMIT 1"
    );

    if (existingOpen && !closeExisting) {
      return res.status(409).json({
        error: `Round "${existingOpen.title}" is currently open. Close it first or pass closeExisting: true.`,
        openRoundId: Number(existingOpen.id),
      });
    }

    const now = nowIso();
    const roundId = await db.transaction(async (tx) => {
      if (existingOpen && closeExisting) {
        await tx.execute(
          `UPDATE ordering_rounds
           SET status = 'closed', closed_at = ?
           WHERE status = 'open'`,
          [now]
        );
      }

      return tx.insert(
        `INSERT INTO ordering_rounds (title, status, opened_by, opened_at, notes)
         VALUES (?, 'open', ?, ?, ?)`,
        [title, req.user.id, now, notes]
      );
    });

    const round = formatRound(
      await db.queryOne(`${roundSummaryQuery} WHERE r.id = ?`, [roundId])
    );

    const notification = await createRoundAnnouncement(db, round, 'opened');
    io.emit('round:updated', { round, action: 'opened', notification });
    res.status(201).json({ round, notification });
  });

  router.patch('/rounds/:id/status', authenticate, requireRole('ddu', 'admin'), async (req, res) => {
    const roundId = Number(req.params.id);
    const status = String(req.body?.status || '').trim();

    if (!['open', 'closed', 'completed'].includes(status)) {
      return res.status(400).json({ error: 'Status must be open, closed, or completed' });
    }

    const existing = await db.queryOne('SELECT * FROM ordering_rounds WHERE id = ?', [roundId]);
    if (!existing) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }

    if (status === 'open') {
      const otherOpen = await db.queryOne(
        "SELECT id, title FROM ordering_rounds WHERE status = 'open' AND id != ? LIMIT 1",
        [roundId]
      );
      if (otherOpen) {
        return res.status(409).json({
          error: `Close active round "${otherOpen.title}" before reopening this round.`,
        });
      }
    }

    const now = nowIso();
    if (status === 'closed') {
      await db.execute(
        `UPDATE ordering_rounds
         SET status = 'closed', closed_at = COALESCE(closed_at, ?)
         WHERE id = ?`,
        [now, roundId]
      );
    } else if (status === 'completed') {
      await db.execute(
        `UPDATE ordering_rounds
         SET status = 'completed',
             closed_at = COALESCE(closed_at, ?),
             completed_at = ?
         WHERE id = ?`,
        [now, now, roundId]
      );
    } else {
      await db.execute(
        `UPDATE ordering_rounds
         SET status = 'open', closed_at = NULL, completed_at = NULL
         WHERE id = ?`,
        [roundId]
      );
    }

    const round = formatRound(
      await db.queryOne(`${roundSummaryQuery} WHERE r.id = ?`, [roundId])
    );

    const notification = await createRoundAnnouncement(db, round, status);
    io.emit('round:updated', { round, action: status, notification });
    res.json({ round, notification });
  });

  return router;
}

module.exports = { createRoundsRouter, formatRound };
