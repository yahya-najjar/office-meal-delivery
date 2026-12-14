const express = require('express');

function createShopsRouter(db, { authenticate }) {
  const router = express.Router();

  router.get('/shops', authenticate, (req, res) => {
    const includeItems = req.query.includeItems !== 'false';
    const shops = db
      .prepare(
        `SELECT s.id, s.name, s.description, s.category, s.phone, s.icon, s.is_active,
                (SELECT COUNT(*) FROM items i WHERE i.shop_id = s.id AND i.is_available = 1) AS item_count
         FROM shops s
         WHERE s.is_active = 1
         ORDER BY s.name ASC`
      )
      .all()
      .map((s) => ({
        id: Number(s.id),
        name: s.name,
        description: s.description,
        category: s.category,
        phone: s.phone,
        icon: s.icon,
        isActive: Boolean(s.is_active),
        itemCount: Number(s.item_count),
      }));

    if (includeItems) {
      const items = db
        .prepare(
          `SELECT id, shop_id, name, description, price, category, is_available
           FROM items
           WHERE is_available = 1
           ORDER BY category ASC, name ASC`
        )
        .all();

      const byShop = new Map();
      for (const item of items) {
        const sid = Number(item.shop_id);
        if (!byShop.has(sid)) byShop.set(sid, []);
        byShop.get(sid).push({
          id: Number(item.id),
          shopId: sid,
          name: item.name,
          description: item.description,
          price: Number(item.price),
          category: item.category,
          isAvailable: Boolean(item.is_available),
        });
      }

      for (const shop of shops) {
        shop.items = byShop.get(shop.id) || [];
      }
    }

    res.json({ shops });
  });

  router.get('/shops/:id/items', authenticate, (req, res) => {
    const shopId = Number(req.params.id);
    const shop = db
      .prepare(
        `SELECT id, name, description, category, phone, icon, is_active
         FROM shops WHERE id = ? AND is_active = 1`
      )
      .get(shopId);

    if (!shop) {
      return res.status(404).json({ error: 'Shop not found' });
    }

    const items = db
      .prepare(
        `SELECT id, shop_id, name, description, price, category, is_available
         FROM items
         WHERE shop_id = ? AND is_available = 1
         ORDER BY category ASC, name ASC`
      )
      .all(shopId)
      .map((item) => ({
        id: Number(item.id),
        shopId: Number(item.shop_id),
        name: item.name,
        description: item.description,
        price: Number(item.price),
        category: item.category,
        isAvailable: Boolean(item.is_available),
      }));

    res.json({
      shop: {
        id: Number(shop.id),
        name: shop.name,
        description: shop.description,
        category: shop.category,
        phone: shop.phone,
        icon: shop.icon,
        isActive: Boolean(shop.is_active),
      },
      items,
    });
  });

  return router;
}

module.exports = { createShopsRouter };
