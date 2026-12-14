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
  const { httpServer, io, db } = await createApp({ dbPath: ':memory:' });
  await new Promise((resolve) => httpServer.listen(0, '127.0.0.1', resolve));
  const { port } = httpServer.address();
  const baseUrl = `http://127.0.0.1:${port}`;
  let dduSocket;
  let empSocket;

  try {
    // 1. Health & production starter accounts (only admin & delivery)
    const health = await api(baseUrl, '/api/health');
    assert.equal(health.status, 200);
    assert.equal(health.data.ok, true);

    const adminLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'admin.omd@ssrc.com', password: '0934@yehyeaO' },
    });
    assert.equal(adminLogin.status, 200);
    const adminToken = adminLogin.data.token;
    assert.equal(adminLogin.data.user.role, 'admin');

    const badLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'admin.omd@ssrc.com', password: 'wrong' },
    });
    assert.equal(badLogin.status, 401);

    const dduLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'delivery.omd@ssrc.com', password: '*3hJd285#cLk' },
    });
    assert.equal(dduLogin.status, 200);
    const dduToken = dduLogin.data.token;
    assert.equal(dduLogin.data.user.role, 'ddu');

    const usersList = await api(baseUrl, '/api/admin/users', { token: adminToken });
    assert.equal(usersList.data.users.length, 2);

    // Verify all 10 seeded departments from screenshot exist
    const deptsList = await api(baseUrl, '/api/admin/departments', { token: adminToken });
    assert.equal(deptsList.data.departments.length, 10);
    const deptNames = deptsList.data.departments.map((d) => d.name);
    for (const expected of [
      'ادارة',
      'البرمجة',
      'امن سيبراني',
      'ذكاء صنعي',
      'شبكات',
      'صيانة',
      'قسم التوصيل',
      'مراقبة',
      'مستودع',
      'مقسم',
    ]) {
      assert.equal(deptNames.includes(expected), true, `Missing seeded department: ${expected}`);
    }

    // Verify both seeded shops & items exist
    const seededShopsRes = await api(baseUrl, '/api/admin/shops', { token: adminToken });
    assert.equal(seededShopsRes.data.shops.length, 2);
    const moajShop = seededShopsRes.data.shops.find((s) => s.name === 'معجنات ع ذوقك');
    const deboShop = seededShopsRes.data.shops.find((s) => s.name === 'ديبو');
    assert.ok(moajShop && moajShop.icon === 'local_pizza' && moajShop.items.length === 8);
    assert.ok(deboShop && deboShop.icon === 'falafel_wrap' && deboShop.items.length === 13);
    const foulLabn = deboShop.items.find((i) => i.name === 'فول بلبن');
    assert.equal(foulLabn.isCustomPrice, true);

    // 2. Admin creates departments, employees, sets password, creates shops & items
    const engDept = await api(baseUrl, '/api/admin/departments', {
      method: 'POST',
      token: adminToken,
      body: { name: 'Engineering', description: 'Software team' },
    });
    assert.equal(engDept.status, 201);
    const engDeptId = engDept.data.department.id;

    const qaDept = await api(baseUrl, '/api/admin/departments', {
      method: 'POST',
      token: adminToken,
      body: { name: 'QA Team', description: 'Quality Assurance' },
    });
    assert.equal(qaDept.status, 201);
    const qaDeptId = qaDept.data.department.id;

    const userAhmed = await api(baseUrl, '/api/admin/users', {
      method: 'POST',
      token: adminToken,
      body: {
        username: 'ahmed@ssrc.com',
        fullName: 'Ahmed Hassan',
        password: 'tempPassword1',
        role: 'employee',
        departmentId: engDeptId,
      },
    });
    assert.equal(userAhmed.status, 201);
    const ahmedId = userAhmed.data.user.id;

    const userLayla = await api(baseUrl, '/api/admin/users', {
      method: 'POST',
      token: adminToken,
      body: {
        username: 'layla@ssrc.com',
        fullName: 'Layla Nabil',
        password: 'oldpassword',
        role: 'employee',
        departmentId: qaDeptId,
      },
    });
    assert.equal(userLayla.status, 201);
    const laylaId = userLayla.data.user.id;

    // Admin resets Layla's password
    const resetPw = await api(baseUrl, `/api/admin/users/${laylaId}/password`, {
      method: 'PATCH',
      token: adminToken,
      body: { password: 'newpassword99' },
    });
    assert.equal(resetPw.status, 200);

    const ahmedLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'ahmed@ssrc.com', password: 'tempPassword1' },
    });
    assert.equal(ahmedLogin.status, 200);
    const ahmedToken = ahmedLogin.data.token;

    const laylaLogin = await api(baseUrl, '/api/auth/login', {
      method: 'POST',
      body: { username: 'layla@ssrc.com', password: 'newpassword99' },
    });
    assert.equal(laylaLogin.status, 200);
    const laylaToken = laylaLogin.data.token;

    // Create 2 shops & meals
    const bakeryRes = await api(baseUrl, '/api/admin/shops', {
      method: 'POST',
      token: adminToken,
      body: { name: 'Golden Bakery', category: 'Bakery', icon: 'bakery_dining' },
    });
    assert.equal(bakeryRes.status, 201);
    const bakeryId = bakeryRes.data.shop.id;

    const grillRes = await api(baseUrl, '/api/admin/shops', {
      method: 'POST',
      token: adminToken,
      body: { name: 'Street Grill', category: 'Sandwiches', icon: 'lunch_dining' },
    });
    assert.equal(grillRes.status, 201);
    const grillId = grillRes.data.shop.id;

    const cheesePieRes = await api(baseUrl, `/api/admin/shops/${bakeryId}/items`, {
      method: 'POST',
      token: adminToken,
      body: { name: 'Cheese Pie', price: 4.5, category: 'Pies' },
    });
    const cheesePie = cheesePieRes.data.item;

    const potatoRes = await api(baseUrl, `/api/admin/shops/${grillId}/items`, {
      method: 'POST',
      token: adminToken,
      body: { name: 'Potato Sandwich', price: 4.0, category: 'Sandwiches' },
    });
    const potatoSandwich = potatoRes.data.item;

    // 3. Connect Employee via WebSocket and verify real-time notification when DDU opens a round!
    empSocket = ioClient(baseUrl, {
      auth: { token: ahmedToken },
      transports: ['websocket'],
    });
    await new Promise((resolve, reject) => {
      empSocket.on('connect', resolve);
      empSocket.on('connect_error', reject);
    });

    const empRoundNotifPromise = new Promise((resolve) => {
      empSocket.once('round:updated', resolve);
    });

    const roundRes = await api(baseUrl, '/api/rounds', {
      method: 'POST',
      token: dduToken,
      body: { title: 'Morning Breakfast', notes: 'Closes at 10:30' },
    });
    assert.equal(roundRes.status, 201);
    const roundId = roundRes.data.round.id;

    const empRoundEvent = await empRoundNotifPromise;
    assert.equal(empRoundEvent.action, 'opened');
    assert.equal(empRoundEvent.round.id, roundId);
    assert.ok(empRoundEvent.notification && empRoundEvent.notification.title.includes('Morning Breakfast'));

    const empFeed = await api(baseUrl, '/api/notifications/feed', { token: ahmedToken });
    assert.equal(empFeed.status, 200);
    assert.equal(empFeed.data.notifications.length, 1);

    dduSocket = ioClient(baseUrl, {
      auth: { token: dduToken },
      transports: ['websocket'],
    });
    await new Promise((resolve, reject) => {
      dduSocket.on('connect', resolve);
      dduSocket.on('connect_error', reject);
    });

    // 4. Ahmed places an order (5 Cheese Pie, 7 Potato Sandwich, 1x فول بلبن at 50)
    // Verify custom-price item without customPrice is rejected
    const missingPriceRes = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: ahmedToken,
      body: { items: [{ itemId: foulLabn.id, quantity: 1 }] },
    });
    assert.equal(missingPriceRes.status, 400);

    const ahmedOrder = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: ahmedToken,
      body: {
        items: [
          { itemId: cheesePie.id, quantity: 5 },
          { itemId: potatoSandwich.id, quantity: 7 },
          { itemId: foulLabn.id, quantity: 1, customPrice: 50 },
        ],
      },
    });
    assert.equal(ahmedOrder.status, 201);

    // 5. Layla places an order (6 Cheese Pie, 17 Potato Sandwich, 1x فول بلبن at 50 + 1x at 100)
    const newOrderPromise = new Promise((resolve) => {
      dduSocket.once('order:new', resolve);
    });
    const laylaOrder = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: laylaToken,
      body: {
        notes: 'Deliver to QA lab',
        items: [
          { itemId: cheesePie.id, quantity: 6 },
          { itemId: potatoSandwich.id, quantity: 17 },
          { itemId: foulLabn.id, quantity: 1, customPrice: 50 },
          { itemId: foulLabn.id, quantity: 1, customPrice: 100 },
        ],
      },
    });
    assert.equal(laylaOrder.status, 201);

    const socketEvent = await newOrderPromise;
    assert.equal(socketEvent.order.id, laylaOrder.data.order.id);
    assert.match(socketEvent.notification.title, /Layla Nabil/);

    // 6. Verify DDU aggregated items across ALL departments (11 Cheese Pie, 24 Potato Sandwich, 2x فول بلبن (50 ل.س), 1x فول بلبن (100 ل.س))
    const overview = await api(baseUrl, `/api/ddu/rounds/${roundId}/overview`, {
      token: dduToken,
    });
    assert.equal(overview.status, 200);
    const aggCheese = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'Cheese Pie');
    const aggPotato = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'Potato Sandwich');
    const aggFoul50 = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'فول بلبن (50 ل.س)');
    const aggFoul100 = overview.data.itemsSummary.allItems.find((i) => i.itemName === 'فول بلبن (100 ل.س)');
    assert.equal(aggCheese.totalQuantity, 11);
    assert.equal(aggPotato.totalQuantity, 24);
    assert.equal(aggFoul50.totalQuantity, 2);
    assert.equal(aggFoul100.totalQuantity, 1);

    // 7. Verify Department Payment Status (not_full_paid -> full_paid)
    const qaDeptSummary = overview.data.departments.find((d) => d.departmentName === 'QA Team');
    assert.equal(qaDeptSummary.paymentStatus, 'not_full_paid');

    const payRes = await api(
      baseUrl,
      `/api/ddu/rounds/${roundId}/users/${laylaId}/payment`,
      { method: 'PATCH', token: dduToken, body: { isPaid: true } }
    );
    assert.equal(payRes.status, 200);

    const overviewAfter = await api(baseUrl, `/api/ddu/rounds/${roundId}/overview`, {
      token: dduToken,
    });
    const qaAfter = overviewAfter.data.departments.find((d) => d.departmentName === 'QA Team');
    const engAfter = overviewAfter.data.departments.find((d) => d.departmentName === 'Engineering');
    assert.equal(qaAfter.paymentStatus, 'full_paid');
    assert.equal(engAfter.paymentStatus, 'not_full_paid');
    assert.equal(ahmedId > 0, true);

    // 8. Close round and verify ordering is blocked while closed
    const closeRes = await api(baseUrl, `/api/rounds/${roundId}/status`, {
      method: 'PATCH',
      token: dduToken,
      body: { status: 'closed' },
    });
    assert.equal(closeRes.status, 200);

    const blockedOrder = await api(baseUrl, '/api/orders', {
      method: 'POST',
      token: laylaToken,
      body: { items: [{ itemId: cheesePie.id, quantity: 1 }] },
    });
    assert.equal(blockedOrder.status, 400);

    // 9. Admin Clear Orders test (closed rounds first, then all — keeps users/depts/shops/items!)
    const clearClosed = await api(baseUrl, '/api/admin/orders?scope=closed', {
      method: 'DELETE',
      token: adminToken,
    });
    assert.equal(clearClosed.status, 200);
    assert.equal(clearClosed.data.deletedRounds, 1);
    assert.equal(clearClosed.data.deletedOrders, 2);

    const statsAfterClear = await api(baseUrl, '/api/admin/stats', { token: adminToken });
    assert.equal(statsAfterClear.data.stats.orders, 0);
    assert.equal(statsAfterClear.data.stats.rounds, 0);
    assert.equal(statsAfterClear.data.stats.departments, 12); // 10 seeded + 2 created
    assert.equal(statsAfterClear.data.stats.users, 4);
    assert.equal(statsAfterClear.data.stats.shops, 4); // 2 seeded + 2 created
    assert.equal(statsAfterClear.data.stats.items, 23); // 21 seeded + 2 created

    console.log('ALL BACKEND TESTS PASSED SUCCESSFULLY!');
  } finally {
    if (empSocket) empSocket.disconnect();
    if (dduSocket) dduSocket.disconnect();
    io.close();
    httpServer.close();
    await db.close();
  }
}

runTests().catch((err) => {
  console.error('TEST FAILED:', err);
  process.exit(1);
});
