const { Server } = require('socket.io');
const { verifyToken } = require('./auth');

function initSocketServer(httpServer, db) {
  const io = new Server(httpServer, {
    cors: {
      origin: '*',
      methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
    },
  });

  io.use(async (socket, next) => {
    const token =
      socket.handshake.auth?.token ||
      (socket.handshake.headers?.authorization || '').replace(/^Bearer\s+/i, '');

    if (!token) {
      return next(new Error('Authentication required'));
    }

    try {
      const payload = verifyToken(token);
      const user = await db.queryOne(
        `SELECT id, username, full_name, role, department_id, is_active
         FROM users WHERE id = ?`,
        [payload.sub]
      );

      if (!user || !Number(user.is_active)) {
        return next(new Error('Inactive user'));
      }

      socket.user = {
        id: Number(user.id),
        username: user.username,
        fullName: user.full_name,
        role: user.role,
        departmentId: user.department_id ? Number(user.department_id) : null,
      };
      return next();
    } catch (_err) {
      return next(new Error('Invalid token'));
    }
  });

  io.on('connection', (socket) => {
    const { id, role, departmentId } = socket.user;
    socket.join(`user:${id}`);
    socket.join(`role:${role}`);
    if (role === 'ddu' || role === 'admin') {
      socket.join('ddu_feed');
    }
    if (departmentId) {
      socket.join(`department:${departmentId}`);
    }

    socket.emit('connected', {
      userId: id,
      role,
      serverTime: new Date().toISOString(),
    });
  });

  return io;
}

module.exports = { initSocketServer };
