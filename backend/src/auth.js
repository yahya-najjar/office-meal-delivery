const crypto = require('node:crypto');
const jwt = require('jsonwebtoken');

const JWT_SECRET =
  process.env.JWT_SECRET || 'office-meal-delivery-dev-secret-change-in-prod';
const JWT_EXPIRES_IN = process.env.JWT_EXPIRES_IN || '30d';

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const derivedKey = crypto.scryptSync(password, salt, 64).toString('hex');
  return `${salt}:${derivedKey}`;
}

function verifyPassword(password, storedHash) {
  if (!storedHash || !storedHash.includes(':')) return false;
  const [salt, keyHex] = storedHash.split(':');
  const keyBuffer = Buffer.from(keyHex, 'hex');
  const derivedBuffer = crypto.scryptSync(password, salt, 64);
  if (keyBuffer.length !== derivedBuffer.length) return false;
  return crypto.timingSafeEqual(keyBuffer, derivedBuffer);
}

function signToken(user) {
  return jwt.sign(
    {
      sub: user.id,
      username: user.username,
      role: user.role,
    },
    JWT_SECRET,
    { expiresIn: JWT_EXPIRES_IN }
  );
}

function verifyToken(token) {
  return jwt.verify(token, JWT_SECRET);
}

function createAuthMiddleware(db) {
  function authenticate(req, res, next) {
    const authHeader = req.headers.authorization || '';
    const token = authHeader.startsWith('Bearer ')
      ? authHeader.slice(7).trim()
      : null;

    if (!token) {
      return res.status(401).json({ error: 'Authentication required' });
    }

    try {
      const payload = verifyToken(token);
      const user = db
        .prepare(
          `SELECT u.id, u.username, u.full_name, u.role, u.department_id, u.is_active,
                  d.name AS department_name
           FROM users u
           LEFT JOIN departments d ON d.id = u.department_id
           WHERE u.id = ?`
        )
        .get(payload.sub);

      if (!user || !user.is_active) {
        return res.status(401).json({ error: 'User account is inactive or not found' });
      }

      req.user = {
        id: Number(user.id),
        username: user.username,
        fullName: user.full_name,
        role: user.role,
        departmentId: user.department_id ? Number(user.department_id) : null,
        departmentName: user.department_name || null,
      };
      return next();
    } catch (err) {
      return res.status(401).json({ error: 'Invalid or expired token' });
    }
  }

  function requireRole(...roles) {
    return (req, res, next) => {
      if (!req.user) {
        return res.status(401).json({ error: 'Authentication required' });
      }
      if (!roles.includes(req.user.role)) {
        return res.status(403).json({ error: 'Insufficient permissions' });
      }
      return next();
    };
  }

  return { authenticate, requireRole };
}

module.exports = {
  hashPassword,
  verifyPassword,
  signToken,
  verifyToken,
  createAuthMiddleware,
};
