const fs = require('node:fs');
const path = require('node:path');
const { DatabaseSync } = require('node:sqlite');
const { Pool } = require('pg');
const { hashPassword } = require('./auth');

const SEED_DEPARTMENTS = [
  { name: 'ادارة', description: '' },
  { name: 'البرمجة', description: '' },
  { name: 'امن سيبراني', description: '' },
  { name: 'ذكاء صنعي', description: '' },
  { name: 'شبكات', description: '' },
  { name: 'صيانة', description: '' },
  { name: 'قسم التوصيل', description: 'Delivery Department' },
  { name: 'مراقبة', description: '' },
  { name: 'مستودع', description: '' },
  { name: 'مقسم', description: '' },
];

const SEED_SHOPS = [
  {
    name: 'معجنات ع ذوقك',
    description: 'معجنات وفطائر طازجة يومياً',
    category: 'معجنات',
    phone: '',
    icon: 'local_pizza',
    items: [
      { name: 'جبنة', price: 20, category: 'معجنات', isCustomPrice: false },
      { name: 'زعتر', price: 20, category: 'معجنات', isCustomPrice: false },
      { name: 'محمرة', price: 20, category: 'معجنات', isCustomPrice: false },
      { name: 'محمرة بقشقوان', price: 50, category: 'معجنات', isCustomPrice: false },
      { name: 'بيتزا', price: 50, category: 'معجنات', isCustomPrice: false },
      { name: 'زعتر خضار', price: 45, category: 'معجنات', isCustomPrice: false },
      { name: 'مرتديلا', price: 50, category: 'معجنات', isCustomPrice: false },
      { name: 'مرتديلا بقشقوان', price: 60, category: 'معجنات', isCustomPrice: false },
    ],
  },
  {
    name: 'ديبو',
    description: 'فلافل وسندويش وفول ومسبحة ومشروبات',
    category: 'فلافل وسندويش',
    phone: '',
    icon: 'falafel_wrap',
    items: [
      { name: 'سندويش فلافل', price: 150, category: 'سندويش', isCustomPrice: false },
      { name: 'سندويش بطاطا', price: 200, category: 'سندويش', isCustomPrice: false },
      { name: 'سندويش بطاطا تشيز', price: 350, category: 'سندويش', isCustomPrice: false },
      { name: 'سندويش السودة', price: 300, category: 'سندويش', isCustomPrice: false },
      { name: 'كولا استرو', price: 50, category: 'مشروبات وخبز', isCustomPrice: false },
      { name: 'ببسي', price: 100, category: 'مشروبات وخبز', isCustomPrice: false },
      { name: 'سفن اب', price: 100, category: 'مشروبات وخبز', isCustomPrice: false },
      { name: 'عيران', price: 50, category: 'مشروبات وخبز', isCustomPrice: false },
      { name: 'خبز سياحي', price: 15, category: 'مشروبات وخبز', isCustomPrice: false },
      { name: 'فول بلبن', price: 0, category: 'فول ومسبحة', isCustomPrice: true },
      { name: 'فول بحمض', price: 0, category: 'فول ومسبحة', isCustomPrice: true },
      { name: 'تسقية بسمنة', price: 0, category: 'فول ومسبحة', isCustomPrice: true },
      { name: 'مسبحة', price: 0, category: 'فول ومسبحة', isCustomPrice: true },
    ],
  },
];

function nowIso() {
  return new Date().toISOString();
}

function convertPlaceholdersToPg(sql) {
  let index = 0;
  let inSingleQuote = false;
  let out = '';
  for (let i = 0; i < sql.length; i++) {
    const ch = sql[i];
    if (ch === "'") {
      if (inSingleQuote && sql[i + 1] === "'") {
        out += "''";
        i++;
        continue;
      }
      inSingleQuote = !inSingleQuote;
      out += ch;
    } else if (ch === '?' && !inSingleQuote) {
      index += 1;
      out += `$${index}`;
    } else {
      out += ch;
    }
  }
  return out;
}

function isUniqueViolation(err) {
  if (!err) return false;
  if (err.code === '23505') return true;
  return String(err.message || '').includes('UNIQUE constraint failed');
}

function createSqliteAdapter(dbPath) {
  const resolvedPath =
    dbPath === ':memory:'
      ? ':memory:'
      : path.resolve(dbPath || path.join(__dirname, '..', 'data', 'food.db'));

  if (resolvedPath !== ':memory:') {
    fs.mkdirSync(path.dirname(resolvedPath), { recursive: true });
  }

  const raw = new DatabaseSync(resolvedPath);
  raw.exec('PRAGMA foreign_keys = ON;');
  if (resolvedPath !== ':memory:') {
    raw.exec('PRAGMA journal_mode = WAL;');
  }

  const adapter = {
    engine: 'sqlite',
    persistent: resolvedPath !== ':memory:' && !process.env.RENDER,
    location: resolvedPath,
    async queryAll(sql, params = []) {
      return raw.prepare(sql).all(...params);
    },
    async queryOne(sql, params = []) {
      const row = raw.prepare(sql).get(...params);
      return row === undefined ? null : row;
    },
    async execute(sql, params = []) {
      const res = raw.prepare(sql).run(...params);
      return {
        changes: Number(res.changes || 0),
        lastInsertId: res.lastInsertRowid !== undefined ? Number(res.lastInsertRowid) : null,
      };
    },
    async insert(sql, params = []) {
      const res = raw.prepare(sql).run(...params);
      return Number(res.lastInsertRowid);
    },
    async execRaw(sql) {
      raw.exec(sql);
    },
    async transaction(fn) {
      raw.exec('BEGIN IMMEDIATE');
      try {
        const result = await fn(adapter);
        raw.exec('COMMIT');
        return result;
      } catch (err) {
        try {
          raw.exec('ROLLBACK');
        } catch (_) {
          // ignore rollback error
        }
        throw err;
      }
    },
    async vacuum() {
      if (resolvedPath !== ':memory:') {
        raw.exec('VACUUM;');
      }
    },
    async close() {
      raw.close();
    },
  };

  return adapter;
}

function createPgAdapter(connectionString) {
  const isLocal =
    connectionString.includes('localhost') || connectionString.includes('127.0.0.1');
  const useSsl = process.env.DB_SSL === 'false' ? false : !isLocal;

  const pool = new Pool({
    connectionString,
    ssl: useSsl ? { rejectUnauthorized: false } : false,
    max: 10,
    idleTimeoutMillis: 30000,
  });

  function wrapQueryable(q) {
    return {
      engine: 'postgres',
      persistent: true,
      async queryAll(sql, params = []) {
        const res = await q.query(convertPlaceholdersToPg(sql), params);
        return res.rows;
      },
      async queryOne(sql, params = []) {
        const res = await q.query(convertPlaceholdersToPg(sql), params);
        return res.rows[0] || null;
      },
      async execute(sql, params = []) {
        const res = await q.query(convertPlaceholdersToPg(sql), params);
        return {
          changes: Number(res.rowCount || 0),
          lastInsertId: res.rows?.[0]?.id !== undefined ? Number(res.rows[0].id) : null,
        };
      },
      async insert(sql, params = []) {
        const pgSql = convertPlaceholdersToPg(sql).trim();
        const withReturning = /\bRETURNING\b/i.test(pgSql)
          ? pgSql
          : `${pgSql} RETURNING id`;
        const res = await q.query(withReturning, params);
        return Number(res.rows[0].id);
      },
      async execRaw(sql) {
        await q.query(sql);
      },
    };
  }

  const base = wrapQueryable(pool);
  return {
    ...base,
    async transaction(fn) {
      const client = await pool.connect();
      const tx = wrapQueryable(client);
      try {
        await client.query('BEGIN');
        const result = await fn(tx);
        await client.query('COMMIT');
        return result;
      } catch (err) {
        try {
          await client.query('ROLLBACK');
        } catch (_) {
          // ignore rollback error
        }
        throw err;
      } finally {
        client.release();
      }
    },
    async vacuum() {
      // PostgreSQL handles autovacuum automatically
    },
    async close() {
      await pool.end();
    },
  };
}

async function createSchema(db) {
  if (db.engine === 'postgres') {
    await db.execRaw(`
      CREATE TABLE IF NOT EXISTS settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      );

      CREATE TABLE IF NOT EXISTS departments (
        id SERIAL PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE TABLE IF NOT EXISTS users (
        id SERIAL PRIMARY KEY,
        username TEXT NOT NULL UNIQUE,
        full_name TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL CHECK(role IN ('employee', 'ddu', 'admin')),
        department_id INTEGER REFERENCES departments(id) ON DELETE SET NULL,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username_lower ON users (LOWER(username));

      CREATE TABLE IF NOT EXISTS shops (
        id SERIAL PRIMARY KEY,
        name TEXT NOT NULL UNIQUE,
        description TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Restaurant',
        phone TEXT NOT NULL DEFAULT '',
        icon TEXT NOT NULL DEFAULT 'restaurant',
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE TABLE IF NOT EXISTS items (
        id SERIAL PRIMARY KEY,
        shop_id INTEGER NOT NULL REFERENCES shops(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        price DOUBLE PRECISION NOT NULL DEFAULT 0,
        is_custom_price INTEGER NOT NULL DEFAULT 0,
        category TEXT NOT NULL DEFAULT 'Main',
        is_available INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE TABLE IF NOT EXISTS ordering_rounds (
        id SERIAL PRIMARY KEY,
        title TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open', 'closed', 'completed')),
        opened_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
        opened_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')),
        closed_at TEXT,
        completed_at TEXT,
        notes TEXT NOT NULL DEFAULT ''
      );

      CREATE TABLE IF NOT EXISTS orders (
        id SERIAL PRIMARY KEY,
        round_id INTEGER NOT NULL REFERENCES ordering_rounds(id) ON DELETE CASCADE,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        department_id INTEGER REFERENCES departments(id) ON DELETE SET NULL,
        department_name_snapshot TEXT NOT NULL,
        total_amount DOUBLE PRECISION NOT NULL DEFAULT 0,
        is_paid INTEGER NOT NULL DEFAULT 0,
        paid_at TEXT,
        paid_marked_by INTEGER REFERENCES users(id) ON DELETE SET NULL,
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE TABLE IF NOT EXISTS order_items (
        id SERIAL PRIMARY KEY,
        order_id INTEGER NOT NULL REFERENCES orders(id) ON DELETE CASCADE,
        shop_id INTEGER REFERENCES shops(id) ON DELETE SET NULL,
        shop_name_snapshot TEXT NOT NULL,
        item_id INTEGER REFERENCES items(id) ON DELETE SET NULL,
        item_name_snapshot TEXT NOT NULL,
        unit_price DOUBLE PRECISION NOT NULL,
        quantity INTEGER NOT NULL CHECK(quantity > 0),
        line_total DOUBLE PRECISION NOT NULL,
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
        id SERIAL PRIMARY KEY,
        round_id INTEGER REFERENCES ordering_rounds(id) ON DELETE CASCADE,
        order_id INTEGER REFERENCES orders(id) ON DELETE CASCADE,
        target_audience TEXT NOT NULL DEFAULT 'ddu',
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        is_read INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL DEFAULT (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'))
      );

      CREATE INDEX IF NOT EXISTS idx_orders_round ON orders(round_id);
      CREATE INDEX IF NOT EXISTS idx_orders_user ON orders(user_id);
      CREATE INDEX IF NOT EXISTS idx_order_items_order ON order_items(order_id);
      CREATE INDEX IF NOT EXISTS idx_items_shop ON items(shop_id);
    `);
  } else {
    await db.execRaw(`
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
        is_custom_price INTEGER NOT NULL DEFAULT 0,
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
        target_audience TEXT NOT NULL DEFAULT 'ddu',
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
  }
}

async function seedInitialData(db) {
  const countRow = await db.queryOne('SELECT COUNT(*) AS count FROM users');
  if (Number(countRow.count) > 0) return;

  const adminPassword = process.env.ADMIN_INIT_PASSWORD || '0934@yehyeaO';
  const deliveryPassword = process.env.DELIVERY_INIT_PASSWORD || '*3hJd285#cLk';

  await db.transaction(async (tx) => {
    await tx.execute(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT (key) DO NOTHING',
      ['app_name', 'Office Meal Delivery']
    );
    await tx.execute(
      'INSERT INTO settings (key, value) VALUES (?, ?) ON CONFLICT (key) DO NOTHING',
      ['currency', 'ل.س ']
    );

    let delivDeptId = null;
    for (const dept of SEED_DEPARTMENTS) {
      await tx.execute(
        'INSERT INTO departments (name, description) VALUES (?, ?) ON CONFLICT (name) DO NOTHING',
        [dept.name, dept.description]
      );
      if (dept.name === 'قسم التوصيل') {
        const row = await tx.queryOne('SELECT id FROM departments WHERE name = ?', [dept.name]);
        if (row) delivDeptId = Number(row.id);
      }
    }

    await tx.execute(
      `INSERT INTO users (username, full_name, password_hash, role, department_id)
       VALUES (?, ?, ?, ?, ?)`,
      ['admin.omd@ssrc.com', 'مدير النظام', hashPassword(adminPassword), 'admin', null]
    );

    await tx.execute(
      `INSERT INTO users (username, full_name, password_hash, role, department_id)
       VALUES (?, ?, ?, ?, ?)`,
      ['delivery.omd@ssrc.com', 'قسم التوصيل', hashPassword(deliveryPassword), 'ddu', delivDeptId]
    );

    for (const shop of SEED_SHOPS) {
      const shopId = await tx.insert(
        `INSERT INTO shops (name, description, category, phone, icon)
         VALUES (?, ?, ?, ?, ?)`,
        [shop.name, shop.description, shop.category, shop.phone, shop.icon]
      );
      for (const item of shop.items) {
        await tx.execute(
          `INSERT INTO items (shop_id, name, description, price, is_custom_price, category)
           VALUES (?, ?, '', ?, ?, ?)`,
          [shopId, item.name, item.price, item.isCustomPrice ? 1 : 0, item.category]
        );
      }
    }
  });
}

async function getSettings(db) {
  const rows = await db.queryAll('SELECT key, value FROM settings');
  const map = {
    appName: 'Office Meal Delivery',
    currency: '$',
  };
  for (const row of rows) {
    if (row.key === 'app_name') map.appName = row.value;
    if (row.key === 'currency') map.currency = row.value;
  }
  return map;
}

async function initDatabase({ dbPath, databaseUrl } = {}) {
  const connUrl =
    databaseUrl !== undefined ? databaseUrl : process.env.DATABASE_URL || '';
  const db =
    connUrl && dbPath !== ':memory:'
      ? createPgAdapter(connUrl)
      : createSqliteAdapter(dbPath || process.env.DB_PATH);

  await createSchema(db);
  // Safe additive migrations for existing databases
  try {
    await db.execRaw(
      "ALTER TABLE notifications ADD COLUMN target_audience TEXT NOT NULL DEFAULT 'ddu'"
    );
  } catch (_) {
    // Column already exists
  }
  try {
    await db.execRaw(
      'ALTER TABLE items ADD COLUMN is_custom_price INTEGER NOT NULL DEFAULT 0'
    );
  } catch (_) {
    // Column already exists
  }
  await seedInitialData(db);
  return db;
}

module.exports = {
  initDatabase,
  getSettings,
  isUniqueViolation,
  nowIso,
  SEED_DEPARTMENTS,
};
