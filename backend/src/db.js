const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const { hashPassword } = require('./auth');

function runInTransaction(db, fn) {
  db.exec('BEGIN IMMEDIATE');
  try {
    const result = fn();
    db.exec('COMMIT');
    return result;
  } catch (err) {
    try {
      db.exec('ROLLBACK');
    } catch (_) {
      // ignore rollback errors
    }
    throw err;
  }
}

function getSettings(db) {
  const rows = db.prepare('SELECT key, value FROM settings').all();
  const map = {
    appName: 'Meal Delivery',
    currency: '$',
  };
  for (const row of rows) {
    if (row.key === 'app_name') map.appName = row.value;
    if (row.key === 'currency') map.currency = row.value;
  }
  return map;
}

function initDatabase(dbPath) {
  const resolvedPath =
    dbPath === ':memory:'
      ? ':memory:'
      : path.resolve(dbPath || path.join(__dirname, '..', 'data', 'food.db'));

  if (resolvedPath !== ':memory:') {
    fs.mkdirSync(path.dirname(resolvedPath), { recursive: true });
  }

  const db = new DatabaseSync(resolvedPath);
  db.exec('PRAGMA foreign_keys = ON;');
  if (resolvedPath !== ':memory:') {
    db.exec('PRAGMA journal_mode = WAL;');
  }

  db.exec(`
    CREATE TABLE IF NOT EXISTS settings (
      key TEXT PRIMARY KEY,
      value TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS departments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      description TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE COLLATE NOCASE,
      full_name TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL CHECK(role IN ('employee', 'ddu', 'admin')),
      department_id INTEGER REFERENCES departments(id) ON DELETE SET NULL,
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS shops (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL UNIQUE,
      description TEXT NOT NULL DEFAULT '',
      category TEXT NOT NULL DEFAULT 'Restaurant',
      phone TEXT NOT NULL DEFAULT '',
      icon TEXT NOT NULL DEFAULT 'restaurant',
      is_active INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      shop_id INTEGER NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      price REAL NOT NULL DEFAULT 0,
      category TEXT NOT NULL DEFAULT 'Main',
      is_available INTEGER NOT NULL DEFAULT 1,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS ordering_rounds (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      title TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open', 'closed', 'completed')),
      opened_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
      opened_at TEXT NOT NULL DEFAULT (datetime('now')),
      closed_at TEXT,
      completed_at TEXT,
      notes TEXT NOT NULL DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS orders (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      round_id INTEGER NOT NULL REFERENCES ordering_rounds(id) ON DELETE CASCADE,
      user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
      department_id INTEGER REFERENCES departments(id) ON DELETE SET NULL,
      department_name_snapshot TEXT NOT NULL,
      total_amount REAL NOT NULL DEFAULT 0,
      is_paid INTEGER NOT NULL DEFAULT 0,
      paid_at TEXT,
      paid_marked_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
      notes TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE TABLE IF NOT EXISTS order_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
      shop_id INTEGER REFERENCES shops(id) ON DELETE SET NULL,
      shop_name_snapshot TEXT NOT NULL,
      item_id INTEGER REFERENCES items(id) ON DELETE SET NULL,
      item_name_snapshot TEXT NOT NULL,
      unit_price REAL NOT NULL,
      quantity INTEGER NOT NULL CHECK(quantity > 0),
      line_total REAL NOT NULL,
      notes TEXT NOT NULL DEFAULT ''
    );

    CREATE TABLE IF NOT EXISTS round_item_progress (
      round_id INTEGER NOT NULL REFERENCES ordering_rounds(id) ON DELETE CASCADE,
      shop_name TEXT NOT NULL,
      item_name TEXT NOT NULL,
      is_prepared INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (round_id, shop_name, item_name)
    );

    CREATE TABLE IF NOT EXISTS notifications (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      round_id INTEGER REFERENCES ordering_rounds(id) ON DELETE CASCADE,
      order_id INTEGER REFERENCES orders(id) ON DELETE CASCADE,
      title TEXT NOT NULL,
      body TEXT NOT NULL,
      is_read INTEGER NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );

    CREATE INDEX IF NOT EXISTS idx_orders_round ON orders(round_id);
    CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id);
    CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items(order_id);
    CREATE INDEX IF NOT EXISTS idx_items_shop ON items(shop_id);
  `);

  seedInitialData(db);
  return db;
}

function seedInitialData(db) {
  const userCount = Number(db.prepare('SELECT COUNT(*) AS count FROM users').get().count);
  if (userCount > 0) return;

  const adminPassword = process.env.ADMIN_INIT_PASSWORD || '0934@yehyeaO';
  const deliveryPassword = process.env.DELIVERY_INIT_PASSWORD || '*3hJd285#cLk';

  runInTransaction(db, () => {
    const insertSetting = db.prepare(
      'INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)'
    );
    insertSetting.run('app_name', 'Office Meal Delivery');
    insertSetting.run('currency', '$');

    const insertDept = db.prepare(
      'INSERT INTO departments (name, description) VALUES (?, ?)'
    );
    const delivDeptId = Number(
      insertDept.run('قسم التوصيل', 'Delivery Department').lastInsertRowid
    );

    const insertUser = db.prepare(
      `INSERT INTO users (username, full_name, password_hash, role, department_id)
       VALUES (?, ?, ?, ?, ?)`
    );
    insertUser.run(
      'admin.omd@ssrc.com',
      'مدير النظام',
      hashPassword(adminPassword),
      'admin',
      null
    );
    insertUser.run(
      'delivery.omd@ssrc.com',
      'قسم التوصيل',
      hashPassword(deliveryPassword),
      'ddu',
      delivDeptId
    );
  });
}

module.exports = {
  initDatabase,
  runInTransaction,
  getSettings,
};
