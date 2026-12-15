import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/ordering_provider.dart';
import '../../widgets/custom_price_dialog.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/ssf_chrome.dart';
import '../../widgets/status_badges.dart';

class ShopMenuScreen extends StatelessWidget {
  final ShopModel shop;
  final VoidCallback onOpenCart;

  const ShopMenuScreen({
    super.key,
    required this.shop,
    required this.onOpenCart,
  });

  @override
  Widget build(BuildContext context) {
    final ordering = context.watch<OrderingProvider>();
    final cart = context.watch<CartProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;

    final latestShop = ordering.shops.firstWhere(
      (sh) => sh.id == shop.id,
      orElse: () => shop,
    );
    final canOrder = ordering.activeRound?.isOpen ?? false;

    final grouped = <String, List<MealItem>>{};
    for (final item in latestShop.items) {
      final cat = item.category.isNotEmpty ? item.category : s.navShops;
      grouped.putIfAbsent(cat, () => []).add(item);
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppTheme.g900,
        foregroundColor: AppTheme.headerText,
        title: Text(latestShop.name),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: InkWell(
              onTap: onOpenCart,
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  gradient: AppTheme.goldGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Badge(
                      isLabelVisible: !cart.isEmpty,
                      backgroundColor: AppTheme.primaryDark,
                      textColor: AppTheme.goldPale,
                      label: Text('${cart.totalItemCount}'),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        size: 18,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      cart.isEmpty
                          ? s.cart
                          : settings.formatPrice(cart.totalAmount),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Sovereign emerald shop banner with gold ornament
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
            child: Stack(
              children: [
                const Positioned.fill(child: SsfOrnamentOverlay(opacity: 0.06)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: AppTheme.buildShopIcon(
                            latestShop.icon,
                            color: AppTheme.primaryDark,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              latestShop.category,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.goldPale,
                              ),
                            ),
                            if (latestShop.description.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                latestShop.description,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: AppTheme.textOnDark.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SsfGoldSeam(),

          if (!canOrder)
            Container(
              width: double.infinity,
              color: AppTheme.warningBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock_rounded,
                    size: 18,
                    color: AppTheme.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.roundClosedMenuBanner,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.warning,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: latestShop.items.isEmpty
                ? Center(
                    child: Text(
                      s.noItemsInShop,
                      style: const TextStyle(color: AppTheme.textSecondary),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    children: grouped.entries.map((group) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10, top: 4),
                            child: Text(
                              group.key,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          ...group.value.map((item) {
                            final qty = cart.quantityOf(item.id);
                            final customEntries = item.isCustomPrice
                                ? cart.entriesForItem(item.id)
                                : const <CartEntry>[];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.name,
                                              style: const TextStyle(
                                                fontSize: 15.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            if (item.description.isNotEmpty) ...[
                                              const SizedBox(height: 3),
                                              Text(
                                                item.description,
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                  color: AppTheme.textSecondary,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 6),
                                            if (item.isCustomPrice)
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 6,
                                                children: [
                                                  StatusPill(
                                                    label: s.customPriceBadge,
                                                    fg: AppTheme.goldDark,
                                                    bg: AppTheme.goldSoft,
                                                    borderColor: AppTheme.gold
                                                        .withValues(alpha: 0.45),
                                                  ),
                                                  ...customEntries.map(
                                                    (e) => StatusPill(
                                                      label:
                                                          '${e.quantity}× (${settings.formatPrice(e.effectiveUnitPrice)})',
                                                      fg: AppTheme.primary,
                                                      bg: AppTheme.mintLight,
                                                    ),
                                                  ),
                                                ],
                                              )
                                            else
                                              Text(
                                                settings.formatPrice(item.price),
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.goldDark,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      if (item.isCustomPrice)
                                        SizedBox(
                                          height: 36,
                                          child: FilledButton.icon(
                                            onPressed: canOrder
                                                ? () async {
                                                    final res =
                                                        await showCustomPriceDialog(
                                                      context,
                                                      item: item,
                                                      shopName: latestShop.name,
                                                    );
                                                    if (res != null) {
                                                      cart.addCustomPriceItem(
                                                        item,
                                                        shopName: latestShop.name,
                                                        customPrice:
                                                            res.customPrice,
                                                        quantity: res.quantity,
                                                      );
                                                    }
                                                  }
                                                : null,
                                            icon: const Icon(
                                              Icons.add_rounded,
                                              size: 18,
                                            ),
                                            label: Text(s.setPriceAction),
                                            style: FilledButton.styleFrom(
                                              backgroundColor: AppTheme.primary,
                                              foregroundColor: Colors.white,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 12,
                                              ),
                                              textStyle: const TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                          ),
                                        )
                                      else
                                        QuantityStepper(
                                          count: qty,
                                          enabled: canOrder,
                                          onIncrement: () => cart.increment(
                                            item,
                                            shopName: latestShop.name,
                                          ),
                                          onDecrement: () =>
                                              cart.decrement(item.id),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 8),
                        ],
                      );
                    }).toList(),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppTheme.border)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SsfGoldButton(
                    onPressed: onOpenCart,
                    height: 50,
                    fullWidth: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(s.viewCartCount(cart.totalItemCount)),
                        Text(
                          settings.formatPrice(cart.totalAmount),
                          style: const TextStyle(fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
