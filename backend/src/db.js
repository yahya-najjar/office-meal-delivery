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

  runInTransaction(db, () => {
    const insertSetting = db.prepare(
      'INSERT OR IGNORE INTO settings (key, value) VALUES (?, ?)'
    );
    insertSetting.run('app_name', 'Office Meal Delivery');
    insertSetting.run('currency', '$');

    const insertDept = db.prepare(
      'INSERT INTO departments (name, description) VALUES (?, ?)'
    );
    const engId = Number(insertDept.run('Engineering', 'Software & IT team').lastInsertRowid);
    const finId = Number(insertDept.run('Finance', 'Accounting & Treasury').lastInsertRowid);
    const hrId = Number(insertDept.run('HR', 'People & Operations').lastInsertRowid);
    const salesId = Number(insertDept.run('Sales', 'Business Development').lastInsertRowid);
    const delivDeptId = Number(
      insertDept.run('Delivery Department', 'Internal meal procurement & delivery').lastInsertRowid
    );

    const insertUser = db.prepare(
      `INSERT INTO users (username, full_name, password_hash, role, department_id)
       VALUES (?, ?, ?, ?, ?)`
    );
    insertUser.run('admin', 'System Administrator', hashPassword('admin123'), 'admin', null);
    const dduId = Number(
      insertUser.run('delivery', 'Delivery Coordinator', hashPassword('delivery123'), 'ddu', delivDeptId).lastInsertRowid
    );
    const ahmedId = Number(
      insertUser.run('ahmed', 'Ahmed Hassan', hashPassword('123456'), 'employee', engId).lastInsertRowid
    );
    const saraId = Number(
      insertUser.run('sara', 'Sara Ali', hashPassword('123456'), 'employee', engId).lastInsertRowid
    );
    const omarId = Number(
      insertUser.run('omar', 'Omar Khaled', hashPassword('123456'), 'employee', finId).lastInsertRowid
    );
    const monaId = Number(
      insertUser.run('mona', 'Mona Saeed', hashPassword('123456'), 'employee', hrId).lastInsertRowid
    );
    insertUser.run('khaled', 'Khaled Mansour', hashPassword('123456'), 'employee', salesId);

    const insertShop = db.prepare(
      `INSERT INTO shops (name, description, category, phone, icon)
       VALUES (?, ?, ?, ?, ?)`
    );
    const bakeryId = Number(
      insertShop.run(
        'Golden Bakery',
        'Fresh stone-oven pies & pastries baked every morning',
        'Bakery',
        '555-0101',
        'bakery_dining'
      ).lastInsertRowid
    );
    const grillId = Number(
      insertShop.run(
        'Street Grill & Sandwiches',
        'Crispy potato sandwiches, falafel & grilled wraps',
        'Sandwiches',
        '555-0102',
        'lunch_dining'
      ).lastInsertRowid
    );
    const cafeId = Number(
      insertShop.run(
        'Fresh Bean Cafe',
        'Hot coffee, iced lattes, tea & fresh juices',
        'Drinks',
        '555-0103',
        'local_cafe'
      ).lastInsertRowid
    );

    const insertItem = db.prepare(
      `INSERT INTO items (shop_id, name, description, price, category)
       VALUES (?, ?, ?, ?, ?)`
    );
    const cheesePieId = Number(
      insertItem.run(bakeryId, 'Cheese Pie', 'Warm melted akkawi & mozzarella pie', 4.5, 'Pies').lastInsertRowid
    );
    const zaatarPieId = Number(
      insertItem.run(bakeryId, 'Zaatar Pie', 'Wild thyme & extra virgin olive oil', 3.0, 'Pies').lastInsertRowid
    );
    insertItem.run(bakeryId, 'Spinach Pie', 'Seasoned baby spinach with lemon & sumac', 3.5, 'Pies');
    insertItem.run(bakeryId, 'Meat Pie', 'Spiced minced beef flatbread', 5.5, 'Pies');

    const potatoSandId = Number(
      insertItem.run(grillId, 'Potato Sandwich', 'Crispy spiced fries wrap with garlic sauce', 4.0, 'Sandwiches').lastInsertRowid
    );
    const falafelId = Number(
      insertItem.run(grillId, 'Falafel Sandwich', 'Crunchy chickpea falafel with tahini & pickles', 3.5, 'Sandwiches').lastInsertRowid
    );
    insertItem.run(grillId, 'Chicken Shawarma', 'Marinated chicken with toum & pickles', 6.5, 'Wraps');
    insertItem.run(grillId, 'Beef Burger', 'Grilled beef patty with cheddar & fries', 8.5, 'Burgers');

    const coffeeId = Number(
      insertItem.run(cafeId, 'Turkish Coffee', 'Rich medium roast cardamom coffee', 2.5, 'Hot Drinks').lastInsertRowid
    );
    const latteId = Number(
      insertItem.run(cafeId, 'Iced Latte', 'Double espresso over cold milk & ice', 4.5, 'Cold Drinks').lastInsertRowid
    );
    insertItem.run(cafeId, 'Mint Tea', 'Fresh brewed black tea with mint leaves', 2.0, 'Hot Drinks');
    insertItem.run(cafeId, 'Fresh Orange Juice', '100% cold-pressed Valencia oranges', 4.0, 'Juices');

    // Seed one active open ordering round with realistic starter orders so DDU views shine immediately
    const roundId = Number(
      db
        .prepare(
          `INSERT INTO ordering_rounds (title, status, opened_by, notes)
           VALUES (?, 'open', ?, ?)`
        )
        .run('Morning Breakfast Round', dduId, 'Orders open until 10:30 AM').lastInsertRowid
    );

    const createSeedOrder = (userId, deptId, deptName, isPaid, notes, lineItems) => {
      const total = lineItems.reduce((sum, li) => sum + li.price * li.qty, 0);
      const orderId = Number(
        db
          .prepare(
            `INSERT INTO orders (round_id, user_id, department_id, department_name_snapshot, total_amount, is_paid, paid_at, paid_marked_by, notes)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`
          )
          .run(
            roundId,
            userId,
            deptId,
            deptName,
            total,
            isPaid ? 1 : 0,
            isPaid ? new Date().toISOString() : null,
            isPaid ? dduId : null,
            notes || ''
          ).lastInsertRowid
      );

      const insLine = db.prepare(
        `INSERT INTO order_items (order_id, shop_id, shop_name_snapshot, item_id, item_name_snapshot, unit_price, quantity, line_total)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
      );
      for (const li of lineItems) {
        insLine.run(
          orderId,
          li.shopId,
          li.shopName,
          li.itemId,
          li.itemName,
          li.price,
          li.qty,
          li.price * li.qty
        );
      }
      return { orderId, total };
    };

    // Engineering: Ahmed paid, Sara not paid yet -> Department shows "Not Full Paid (1/2 paid)"
    createSeedOrder(ahmedId, engId, 'Engineering', true, 'Extra garlic sauce please', [
      { shopId: bakeryId, shopName: 'Golden Bakery', itemId: cheesePieId, itemName: 'Cheese Pie', price: 4.5, qty: 2 },
      { shopId: grillId, shopName: 'Street Grill & Sandwiches', itemId: potatoSandId, itemName: 'Potato Sandwich', price: 4.0, qty: 3 },
      { shopId: cafeId, shopName: 'Fresh Bean Cafe', itemId: coffeeId, itemName: 'Turkish Coffee', price: 2.5, qty: 1 },
    ]);
    createSeedOrder(saraId, engId, 'Engineering', false, '', [
      { shopId: bakeryId, shopName: 'Golden Bakery', itemId: cheesePieId, itemName: 'Cheese Pie', price: 4.5, qty: 1 },
      { shopId: grillId, shopName: 'Street Grill & Sandwiches', itemId: potatoSandId, itemName: 'Potato Sandwich', price: 4.0, qty: 2 },
      { shopId: cafeId, shopName: 'Fresh Bean Cafe', itemId: latteId, itemName: 'Iced Latte', price: 4.5, qty: 1 },
    ]);

    // Finance: Omar paid -> Department shows "Full Paid"
    createSeedOrder(omarId, finId, 'Finance', true, '', [
      { shopId: bakeryId, shopName: 'Golden Bakery', itemId: cheesePieId, itemName: 'Cheese Pie', price: 4.5, qty: 2 },
      { shopId: bakeryId, shopName: 'Golden Bakery', itemId: zaatarPieId, itemName: 'Zaatar Pie', price: 3.0, qty: 1 },
      { shopId: grillId, shopName: 'Street Grill & Sandwiches', itemId: falafelId, itemName: 'Falafel Sandwich', price: 3.5, qty: 2 },
    ]);

    // HR: Mona unpaid -> Department shows "Not Full Paid (0/1 paid)"
    createSeedOrder(monaId, hrId, 'HR', false, 'No pickles on sandwich', [
      { shopId: grillId, shopName: 'Street Grill & Sandwiches', itemId: potatoSandId, itemName: 'Potato Sandwich', price: 4.0, qty: 2 },
      { shopId: cafeId, shopName: 'Fresh Bean Cafe', itemId: latteId, itemName: 'Iced Latte', price: 4.5, qty: 1 },
    ]);
  });
}

module.exports = {
  initDatabase,
  runInTransaction,
  getSettings,
};
