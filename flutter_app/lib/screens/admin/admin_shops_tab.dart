import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/ssf_chrome.dart';
import '../../widgets/status_badges.dart';

class AdminShopsTab extends StatefulWidget {
  const AdminShopsTab({super.key});

  @override
  State<AdminShopsTab> createState() => _AdminShopsTabState();
}

class _AdminShopsTabState extends State<AdminShopsTab> {
  List<ShopModel> _shops = [];
  bool _loading = true;

  static const _iconChoices = [
    ('local_pizza', 'بيتزا / معجنات', 'Pizza / Pastries'),
    ('falafel_wrap', 'سندويش فلافل', 'Falafel Wrap'),
    ('restaurant', 'مطعم', 'Restaurant'),
    ('bakery_dining', 'مخبز', 'Bakery'),
    ('lunch_dining', 'سندويشات / مشاوي', 'Sandwiches / Grill'),
    ('local_cafe', 'مقهى / مشروبات', 'Cafe / Drinks'),
    ('fastfood', 'وجبات سريعة', 'Fast Food'),
    ('ramen_dining', 'أطباق ساخنة', 'Noodles / Bowls'),
    ('icecream', 'حلويات', 'Desserts'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await context.read<ApiService>().get('/api/admin/shops');
      final raw = (res['shops'] as List<dynamic>?) ?? const [];
      setState(() {
        _shops = raw
            .map((e) => ShopModel.fromJson(e as Map<String, dynamic>))
            .toList();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showShopDialog({ShopModel? existing}) async {
    final s = context.trRead;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final catCtrl = TextEditingController(
      text: existing?.category ?? (s.isAr ? 'مطعم' : 'Restaurant'),
    );
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String icon = existing?.icon ?? 'restaurant';
    bool isActive = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? s.createShop : s.editShop),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.shopName,
                      hintText: s.shopNameHint,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: catCtrl,
                    decoration: InputDecoration(
                      labelText: s.categoryLabel,
                      hintText: s.categoryHint,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: s.descriptionOpt,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    decoration: InputDecoration(
                      labelText: s.phoneForDdu,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _iconChoices.any((c) => c.$1 == icon)
                        ? icon
                        : 'restaurant',
                    decoration: InputDecoration(labelText: s.shopIconLabel),
                    items: _iconChoices
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.$1,
                            child: Row(
                              children: [
                                AppTheme.buildShopIcon(
                                  c.$1,
                                  color: AppTheme.primary,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(s.isAr ? c.$2 : c.$3),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setLocal(() => icon = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.shopActive),
                    value: isActive,
                    onChanged: (v) => setLocal(() => isActive = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing == null ? s.createShop : s.save),
            ),
          ],
        ),
      ),
    );

    if (saved != true || nameCtrl.text.trim().isEmpty || !mounted) return;

    try {
      final api = context.read<ApiService>();
      final payload = {
        'name': nameCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'category': catCtrl.text.trim(),
        'phone': phoneCtrl.text.trim(),
        'icon': icon,
        'isActive': isActive,
      };
      if (existing == null) {
        await api.post('/api/admin/shops', payload);
      } else {
        await api.put('/api/admin/shops/${existing.id}', payload);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _deleteShop(ShopModel shop) async {
    final s = context.trRead;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteShop),
        content: Text(s.deleteShopConfirm(shop.name, shop.items.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    try {
      await context.read<ApiService>().delete('/api/admin/shops/${shop.id}');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _showItemDialog({
    required ShopModel shop,
    MealItem? existing,
  }) async {
    final s = context.trRead;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final priceCtrl = TextEditingController(
      text: (existing != null && !existing.isCustomPrice)
          ? existing.price.toString()
          : '',
    );
    final catCtrl = TextEditingController(
      text: existing?.category ?? (s.isAr ? 'رئيسي' : 'Main'),
    );
    bool isCustomPrice = existing?.isCustomPrice ?? false;
    bool isAvailable = existing?.isAvailable ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null
                ? s.addItemToShop(shop.name)
                : s.editItemInShop(shop.name),
          ),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: s.itemName,
                      hintText: s.itemNameHint,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      s.customPriceAdminToggle,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    value: isCustomPrice,
                    onChanged: (v) => setLocal(() => isCustomPrice = v),
                  ),
                  if (!isCustomPrice) ...[
                    const SizedBox(height: 8),
                    TextField(
                      controller: priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: s.priceLabel,
                        hintText: '50',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: catCtrl,
                    decoration: InputDecoration(
                      labelText: s.menuCategory,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: s.descriptionOpt,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(s.availableForOrder),
                    value: isAvailable,
                    onChanged: (v) => setLocal(() => isAvailable = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(existing == null ? s.addItem : s.save),
            ),
          ],
        ),
      ),
    );

    if (saved != true || nameCtrl.text.trim().isEmpty || !mounted) return;

    final price = isCustomPrice ? 0.0 : (double.tryParse(priceCtrl.text.trim()) ?? 0.0);
    try {
      final api = context.read<ApiService>();
      final payload = {
        'name': nameCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'price': price,
        'isCustomPrice': isCustomPrice,
        'category': catCtrl.text.trim(),
        'isAvailable': isAvailable,
      };
      if (existing == null) {
        await api.post('/api/admin/shops/${shop.id}/items', payload);
      } else {
        await api.put('/api/admin/items/${existing.id}', payload);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  Future<void> _deleteItem(MealItem item) async {
    try {
      await context.read<ApiService>().delete('/api/admin/items/${item.id}');
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppTheme.danger),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;

    return _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${s.navShopsItems} (${_shops.length})',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                    SsfGoldButton(
                      onPressed: () => _showShopDialog(),
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.add_business_rounded, size: 18),
                          const SizedBox(width: 6),
                          Text(s.addShop, style: const TextStyle(fontSize: 13.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ..._shops.map(
                  (shop) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: ExpansionTile(
                        initiallyExpanded: _shops.length <= 4,
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.g900, AppTheme.primary],
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Center(
                            child: AppTheme.buildShopIcon(
                              shop.icon,
                              color: AppTheme.goldPale,
                              size: 22,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                shop.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                            if (!shop.isActive)
                              StatusPill(
                                label: s.hidden,
                                fg: AppTheme.textSecondary,
                                bg: AppTheme.surfaceAlt,
                              ),
                          ],
                        ),
                        subtitle: Text(
                          '${shop.category} • ${s.itemsCount(shop.items.length)}${shop.phone.isNotEmpty ? ' • ${shop.phone}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: s.addItem,
                              onPressed: () => _showItemDialog(shop: shop),
                              icon: const Icon(
                                Icons.add_circle_outline_rounded,
                                color: AppTheme.primary,
                              ),
                            ),
                            IconButton(
                              tooltip: s.editShop,
                              onPressed: () => _showShopDialog(existing: shop),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: s.deleteShop,
                              onPressed: () => _deleteShop(shop),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppTheme.danger,
                              ),
                            ),
                          ],
                        ),
                        children: [
                          const Divider(height: 1),
                          if (shop.items.isEmpty)
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    s.noMenuItemsYet,
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _showItemDialog(shop: shop),
                                    icon: const Icon(Icons.add_rounded),
                                    label: Text(s.addFirstItem),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...shop.items.map(
                              (item) => ListTile(
                                dense: true,
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          decoration: item.isAvailable
                                              ? null
                                              : TextDecoration.lineThrough,
                                        ),
                                      ),
                                    ),
                                    if (item.isCustomPrice)
                                      StatusPill(
                                        label: s.customPriceBadge,
                                        fg: AppTheme.goldDark,
                                        bg: AppTheme.goldSoft,
                                      )
                                    else
                                      Text(
                                        settings.formatPrice(item.price),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.goldDark,
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Text(
                                  '${item.category}${item.description.isNotEmpty ? ' • ${item.description}' : ''}${item.isAvailable ? '' : ' • ${s.unavailable}'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: s.edit,
                                      onPressed: () => _showItemDialog(
                                        shop: shop,
                                        existing: item,
                                      ),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: s.delete,
                                      onPressed: () => _deleteItem(item),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: AppTheme.danger,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
  }
}
