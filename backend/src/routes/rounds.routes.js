const express = require('express');
const { runInTransaction } = require('../db');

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

  router.get('/rounds/active', authenticate, (_req, res) => {
    const openRound = db
      .prepare(`${roundSummaryQuery} WHERE r.status = 'open' ORDER BY r.id DESC LIMIT 1`)
      .get();

    const latestRound = openRound
      ? openRound
      : db.prepare(`${roundSummaryQuery} ORDER BY r.id DESC LIMIT 1`).get();

    res.json({
      activeRound: formatRound(openRound),
      latestRound: formatRound(latestRound),
    });
  });

  router.get('/rounds', authenticate, (_req, res) => {
    const rows = db
      .prepare(`${roundSummaryQuery} ORDER BY r.id DESC LIMIT 50`)
      .all();

    res.json({
      rounds: rows.map(formatRound),
    });
  });

  router.post('/rounds', authenticate, requireRole('ddu', 'admin'), (req, res) => {
    const title = String(req.body?.title || '').trim();
    const notes = String(req.body?.notes || '').trim();
    const closeExisting = Boolean(req.body?.closeExisting);

    if (!title) {
      return res.status(400).json({ error: 'Round title is required' });
    }

    const existingOpen = db
      .prepare("SELECT id, title FROM ordering_rounds WHERE status = 'open' LIMIT 1")
      .get();

    if (existingOpen && !closeExisting) {
      return res.status(409).json({
        error: `Round "${existingOpen.title}" is currently open. Close it first or pass closeExisting: true.`,
        openRoundId: Number(existingOpen.id),
      });
    }

    const roundId = runInTransaction(db, () => {
      if (existingOpen && closeExisting) {
        db.prepare(
          `UPDATE ordering_rounds
           SET status = 'closed', closed_at = datetime('now')
           WHERE status = 'open'`
        ).run();
      }

      const result = db
        .prepare(
          `INSERT INTO ordering_rounds (title, status, opened_by, notes)
           VALUES (?, 'open', ?, ?)`
        )
        .run(title, req.user.id, notes);

      return Number(result.lastInsertRowid);
    });

    const round = formatRound(
      db.prepare(`${roundSummaryQuery} WHERE r.id = ?`).get(roundId)
    );

    io.emit('round:updated', { round, action: 'opened' });
    res.status(201).json({ round });
  });

  router.patch('/rounds/:id/status', authenticate, requireRole('ddu', 'admin'), (req, res) => {
    const roundId = Number(req.params.id);
    const status = String(req.body?.status || '').trim();

    if (!['open', 'closed', 'completed'].includes(status)) {
      return res.status(400).json({ error: 'Status must be open, closed, or completed' });
    }

    const existing = db.prepare('SELECT * FROM ordering_rounds WHERE id = ?').get(roundId);
    if (!existing) {
      return res.status(404).json({ error: 'Ordering round not found' });
    }

    if (status === 'open') {
      const otherOpen = db
        .prepare("SELECT id, title FROM ordering_rounds WHERE status = 'open' AND id != ? LIMIT 1")
        .get(roundId);
      if (otherOpen) {
        return res.status(409).json({
          error: `Close active round "${otherOpen.title}" before reopening this round.`,
        });
      }
    }

    if (status === 'closed') {
      db.prepare(
        `UPDATE ordering_rounds
         SET status = 'closed', closed_at = COALESCE(closed_at, datetime('now'))
         WHERE id = ?`
      ).run(roundId);
    } else if (status === 'completed') {
      db.prepare(
        `UPDATE ordering_rounds
         SET status = 'completed',
             closed_at = COALESCE(closed_at, datetime('now')),
             completed_at = datetime('now')
         WHERE id = ?`
      ).run(roundId);
    } else {
      db.prepare(
        `UPDATE ordering_rounds
         SET status = 'open', closed_at = NULL, completed_at = NULL
         WHERE id = ?`
      ).run(roundId);
    }

    const round = formatRound(
      db.prepare(`${roundSummaryQuery} WHERE r.id = ?`).get(roundId)
    );

    io.emit('round:updated', { round, action: status });
    res.json({ round });
  });

  return router;
}

module.exports = { createRoundsRouter, formatRound };
