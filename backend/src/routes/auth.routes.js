const express = require('express');
const { verifyPassword, signToken } = require('../auth');
const { getSettings } = require('../db');

function createAuthRouter(db, { authenticate }) {
  const router = express.Router();

  router.get('/settings', async (_req, res) => {
    res.json({ settings: await getSettings(db) });
  });

  router.post('/auth/login', async (req, res) => {
    const username = String(req.body?.username || '').trim();
    const password = String(req.body?.password || '');

    if (!username || !password) {
      return res.status(400).json({ error: 'Username and password are required' });
    }

    const row = await db.queryOne(
      `SELECT u.id, u.username, u.full_name, u.password_hash, u.role, u.department_id, u.is_active,
              d.name AS department_name
       FROM users u
       LEFT JOIN departments d ON d.id = u.department_id
       WHERE LOWER(u.username) = LOWER(?)`,
      [username]
    );

    if (!row || !verifyPassword(password, row.password_hash)) {
      return res.status(401).json({ error: 'Invalid username or password' });
    }

    if (!Number(row.is_active)) {
      return res.status(403).json({ error: 'Your account has been deactivated. Contact admin.' });
    }

    const user = {
      id: Number(row.id),
      username: row.username,
      fullName: row.full_name,
      role: row.role,
      departmentId: row.department_id ? Number(row.department_id) : null,
      departmentName: row.department_name || null,
    };

    const token = signToken(user);
    return res.json({
      token,
      user,
      settings: await getSettings(db),
    });
  });

  router.get('/auth/me', authenticate, async (req, res) => {
    res.json({
      user: req.user,
      settings: await getSettings(db),
    });
  });

  return router;
}

module.exports = { createAuthRouter };
