const assert = require('node:assert/strict');
const { io: ioClient } = require('socket.io-client');
const { createApp } = require('../src/server');

async function api(baseUrl, path, { method = 'GET', token, body } = {}) {
  const headers = { 'Content-Type': 'application/json' };
  if (token) headers.Authorization = `Bearer ${token}`;
  const res = await fetch(`${baseUrl}${path}`, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const data = await res.json();
  return { status: res.status, data };
}

async function runTests() {
  const { httpServer, io, db } = createApp({ dbPath: ':memory:' });
  await new Promise((resolve) => httpServer.listen(0, '127.0.0.1', resolve));
  const { port } = httpServer.address();
  const baseUrl = `http://127.0.0.1:${port}`;
  let dduSocket;

  try {
    // 1. Health & seed login
    const health = await api(baseUrl, '/api/health');
    assert.equal(health.status, 200);
    assert.equal(health.data.ok, true);

    const adminLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'admin', password: 'admin123' },
    });
    assert.equal(adminLogin.status, 200);
    const adminToken = adminLogin.data.token;
    assert.equal(adminLogin.data.user.role, 'admin');

    const badLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'admin', password: 'wrong' },
    });
    assert.equal(badLogin.status, 401);

    const dduLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'delivery', password: 'delivery123' },
    });
    assert.equal(dduLogin.status, 200);
    const dduToken = dduLogin.data.token;

    // 2. Admin creates department, user, sets password, creates shop & item
    const newDept = await api(baseUrl, '/api/admin/departments', {
      method: 'POST',
      token: adminToken,
      body: { name: 'QA Team', description: 'Quality Assurance' },
    });
    assert.equal(newDept.status, 201);
    const qaDeptId = newDept.data.department.id;

    const newUser = await api(baseUrl, '/api/admin/users', {
      method: 'POST',
      token: adminToken,
      body: {
        username: 'layla',
        fullName: 'Layla Nabil',
        password: 'oldpassword',
        role: 'employee',
        departmentId: qaDeptId,
      },
    });
    assert.equal(newUser.status, 201);
    const laylaId = newUser.data.user.id;

    // Admin resets Layla's password
    const resetPw = await api(baseUrl, `/api/admin/users/${laylaId}/password`, {
      method: 'PATCH',
      token: adminToken,
      body: { password: 'newpassword99' },
    });
    assert.equal(resetPw.status, 200);

    const laylaLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'layla', password: 'newpassword99' },
    });
    assert.equal(laylaLogin.status, 200);
    const laylaToken = laylaLogin.data.token;

    // 3. Connect DDU via WebSocket for real-time order notification
    dduSocket = ioClient(baseUrl, {
      auth: { token: dduToken },
      transports: ['websocket'],
    });
    await new Promise((resolve, reject) => {
      dduSocket.on('connect', resolve);
      dduSocket.on('connect_error', reject);
    });

    const newOrderPromise = new Promise((resolve) => {
      dduSocket.once('order:new', resolve);
    });

    // 4. Layla fetches shops & items and places a multi-shop order
    const shopsRes = await api(baseUrl, '/api/shops', { token: laylaToken });
    assert.equal(shopsRes.status, 200);
    const bakery = shopsRes.data.shops.find((s) => s.name === 'Golden Bakery');
    const grill = shopsRes.data.shops.find((s) => s.name === 'Street Grill & Sandwiches');
    const cheesePie = bakery.items.find((i) => i.name === 'Cheese Pie');
    const potatoSandwich = grill.items.find((i) => i.name === 'Potato Sandwich');

    const orderRes = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: laylaToken,
      body: {
        notes: 'Deliver to QA lab',
        items: [
          { itemId: cheesePie.id, quantity: 6 },
          { itemId: potatoSandwich.id, quantity: 17 },
        ],
      },
    });
    assert.equal(orderRes.status, 201);
    assert.equal(orderRes.data.order.items.length, 2);

    // 5. Verify DDU received real-time notification via WebSocket!
    const socketEvent = await newOrderPromise;
    assert.equal(socketEvent.order.id, orderRes.data.order.id);
    assert.match(socketEvent.notification.title, /Layla Nabil/);

    // 6. Verify DDU aggregated items across ALL departments
    // Seed had: Cheese Pie = 2 (Ahmed) + 1 (Sara) + 2 (Omar) = 5 -> +6 (Layla) = 11!
    // Seed had: Potato Sandwich = 3 (Ahmed) + 2 (Sara) + 2 (Mona) = 7 -> +17 (Layla) = 24!
    const roundId = orderRes.data.order.roundId;
    const overview = await api(baseUrl, `/api/ddu/rounds/${roundId}/overview`, {
      token: dduToken,
    });
    assert.equal(overview.status, 200);

    const aggCheese = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'Cheese Pie');
    const aggPotato = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'Potato Sandwich');
    assert.equal(aggCheese.totalQuantity, 11);
    assert.equal(aggPotato.totalQuantity, 24);

    // 7. Verify Department Payment Status (Full Paid vs Not Full Paid)
    const finDept = overview.data.departments.find((d) => d.departmentName === 'Finance');
    const engDept = overview.data.departments.find((d) => d.departmentName === 'Engineering');
    const qaDept = overview.data.departments.find((d) => d.departmentName === 'QA Team');

    assert.equal(finDept.paymentStatus, 'full_paid');
    assert.equal(engDept.paymentStatus, 'not_full_paid');
    assert.equal(engDept.paidUsers, 1);
    assert.equal(engDept.unpaidUsers, 1);
    assert.equal(qaDept.paymentStatus, 'not_full_paid');

    // Mark Layla as Paid -> QA Team should flip to full_paid!
    const paymentEventPromise = new Promise((resolve) => {
      dduSocket.once('payment:updated', resolve);
    });
    const payRes = await api(
      baseUrl,
      `/api/ddu/rounds/${roundId}/users/${laylaId}/payment`,
      { method: 'PATCH', token: dduToken, body: { isPaid: true } }
    );
    assert.equal(payRes.status, 200);
    await paymentEventPromise;

    const overviewAfter = await api(baseUrl, `/api/ddu/rounds/${roundId}/overview`, {
      token: dduToken,
    });
    const qaDeptAfter = overviewAfter.data.departments.find(
      (d) => d.departmentName === 'QA Team'
    );
    assert.equal(qaDeptAfter.paymentStatus, 'full_paid');

    // 8. Close round and verify ordering is blocked while closed
    const closeRes = await api(baseUrl, `/api/rounds/${roundId}/status`, {
      method: 'PATCH',
      token: dduToken,
      body: { status: 'closed' },
    });
    assert.equal(closeRes.status, 200);
    assert.equal(closeRes.data.round.status, 'closed');

    const blockedOrder = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: laylaToken,
      body: { items: [{ itemId: cheesePie.id, quantity: 1 }] },
    });
    assert.equal(blockedOrder.status, 400);

    // Open a fresh round cleanly
    const nextRound = await api(baseUrl, '/api/rounds', {
      method: 'POST',
      token: dduToken,
      body: { title: 'Lunch Round' },
    });
    assert.equal(nextRound.status, 201);
    assert.equal(nextRound.data.round.status, 'open');

    console.log('ALL BACKEND TESTS PASSED SUCCESSFULLY!');
  } finally {
    if (dduSocket) dduSocket.disconnect();
    io.close();
    httpServer.close();
    db.close();
  }
}

runTests().catch((err) => {
  console.error('TEST FAILED:', err);
  process.exit(1);
});
