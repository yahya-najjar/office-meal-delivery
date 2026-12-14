const fs = require('node:fs');
const http = require('node:http');
const path = require('node:path');
const express = require('express');
const cors = require('cors');

// Load .env.local / .env automatically when running locally (without overwriting explicit env vars)
for (const candidate of [
  path.resolve(__dirname, '..', '.env.local'),
  path.resolve(__dirname, '..', '.env'),
  path.resolve(__dirname, '..', '..', '.env.local'),
  path.resolve(__dirname, '..', '..', '.env'),
]) {
  if (fs.existsSync(candidate) && typeof process.loadEnvFile === 'function') {
    try {
      process.loadEnvFile(candidate);
    } catch (_) {
      // ignore parse errors
    }
  }
}

const { initDatabase } = require('./db');
const { createAuthMiddleware } = require('./auth');
const { initSocketServer } = require('./socket');
const { createAuthRouter } = require('./routes/auth.routes');
const { createShopsRouter } = require('./routes/shops.routes');
const { createRoundsRouter } = require('./routes/rounds.routes');
const { createOrdersRouter } = require('./routes/orders.routes');
const { createDduRouter } = require('./routes/ddu.routes');
const { createAdminRouter } = require('./routes/admin.routes');

async function createApp({ dbPath, databaseUrl } = {}) {
  const db = await initDatabase({ dbPath, databaseUrl });
  const app = express();
  const httpServer = http.createServer(app);
  const io = initSocketServer(httpServer, db);
  const authMiddleware = createAuthMiddleware(db);

  app.set('trust proxy', 1);
  app.use(cors({ origin: '*' }));
  app.use(express.json({ limit: '2mb' }));

  app.get('/api/health', (_req, res) => {
    res.json({
      ok: true,
      dbEngine: db.engine,
      dbPersistent: Boolean(db.persistent),
      time: new Date().toISOString(),
    });
  });

  app.use('/api', createAuthRouter(db, authMiddleware));
  app.use('/api', createShopsRouter(db, authMiddleware));
  app.use('/api', createRoundsRouter(db, io, authMiddleware));
  app.use('/api', createOrdersRouter(db, io, authMiddleware));
  app.use('/api', createDduRouter(db, io, authMiddleware));
  app.use('/api', createAdminRouter(db, io, authMiddleware));

  // Serve the compiled Flutter Web bundle (backend/public for cloud/Docker, or flutter_app/build/web locally)
  const publicWebDir = path.resolve(__dirname, '..', 'public');
  const localWebDir = path.resolve(__dirname, '..', '..', 'flutter_app', 'build', 'web');
  const webBuildDir = fs.existsSync(path.join(publicWebDir, 'index.html'))
    ? publicWebDir
    : localWebDir;

  if (process.env.SERVE_WEB !== 'false' && fs.existsSync(path.join(webBuildDir, 'index.html'))) {
    app.use(express.static(webBuildDir));
    app.get(/^(?!\/api|\/socket\.io).*/, (_req, res) => {
      res.sendFile(path.join(webBuildDir, 'index.html'));
    });
  }

  // Centralized error handler
  app.use((err, _req, res, _next) => {
    console.error('[Server Error]', err);
    res.status(500).json({ error: 'Internal server error' });
  });

  return { app, httpServer, io, db };
}

if (require.main === module) {
  const port = Number(process.env.PORT || 3000);
  const host = process.env.HOST || '0.0.0.0';
  createApp()
    .then(({ httpServer, db }) => {
      httpServer.listen(port, host, () => {
        console.log(
          `Meal Delivery backend listening on http://${host}:${port} (db=${db.engine}, persistent=${db.persistent})`
        );
      });
    })
    .catch((err) => {
      console.error('Failed to initialize server:', err);
      process.exit(1);
    });
}

module.exports = { createApp };
