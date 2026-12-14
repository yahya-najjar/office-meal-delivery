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
import 'shop_menu_screen.dart';

class ShopsScreen extends StatefulWidget {
  final VoidCallback onOpenCart;

  const ShopsScreen({super.key, required this.onOpenCart});

  @override
  State<ShopsScreen> createState() => _ShopsScreenState();
}

class _ShopsScreenState extends State<ShopsScreen> {
  String _search = '';
  String _selectedCategory = '__ALL__';

  @override
  Widget build(BuildContext context) {
    final ordering = context.watch<OrderingProvider>();
    final cart = context.watch<CartProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;

    if (ordering.isLoading && ordering.shops.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final categories = <String>{
      '__ALL__',
      ...ordering.shops.map((sh) => sh.category).where((c) => c.isNotEmpty),
    }.toList();

    final query = _search.trim().toLowerCase();
    final filteredShops = ordering.shops.where((shop) {
      if (_selectedCategory != '__ALL__' && shop.category != _selectedCategory) {
        return false;
      }
      if (query.isEmpty) return true;
      return shop.name.toLowerCase().contains(query) ||
          shop.description.toLowerCase().contains(query) ||
          shop.items.any((i) => i.name.toLowerCase().contains(query));
    }).toList();

    final matchingMeals = <({ShopModel shop, MealItem item})>[];
    if (query.isNotEmpty) {
      for (final shop in ordering.shops) {
        for (final item in shop.items) {
          if (item.name.toLowerCase().contains(query) ||
              item.description.toLowerCase().contains(query)) {
            matchingMeals.add((shop: shop, item: item));
          }
        }
      }
    }

    final canOrder = ordering.activeRound?.isOpen ?? false;

    return RefreshIndicator(
      onRefresh: () => ordering.loadAll(),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth >= 1100
              ? 3
              : constraints.maxWidth >= 680
                  ? 2
                  : 1;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: InputDecoration(
                          hintText: s.searchShopsHint,
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppTheme.primaryLight,
                          ),
                          suffixIcon: _search.isNotEmpty
                              ? IconButton(
                                  onPressed: () => setState(() => _search = ''),
                                  icon: const Icon(Icons.close_rounded),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: categories.map((cat) {
                            final selected = cat == _selectedCategory;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(cat == '__ALL__' ? s.all : cat),
                                selected: selected,
                                onSelected: (_) =>
                                    setState(() => _selectedCategory = cat),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (matchingMeals.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                    child: Text(
                      s.matchingMeals,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.separated(
                    itemCount: matchingMeals.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = matchingMeals[index];
                      final count = cart.quantityOf(entry.item.id);
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.item.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      entry.item.isCustomPrice
                                          ? '${entry.shop.name} • ${s.customPriceBadge}'
                                          : '${entry.shop.name} • ${settings.formatPrice(entry.item.price)}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (entry.item.isCustomPrice)
                                SizedBox(
                                  height: 36,
                                  child: FilledButton.icon(
                                    onPressed: canOrder
                                        ? () async {
                                            final res =
                                                await showCustomPriceDialog(
                                              context,
                                              item: entry.item,
                                              shopName: entry.shop.name,
                                            );
                                            if (res != null) {
                                              cart.addCustomPriceItem(
                                                entry.item,
                                                shopName: entry.shop.name,
                                                customPrice: res.customPrice,
                                                quantity: res.quantity,
                                              );
                                            }
                                          }
                                        : null,
                                    icon: const Icon(Icons.add_rounded, size: 18),
                                    label: Text(
                                      count > 0
                                          ? '${s.setPriceAction} ($count)'
                                          : s.setPriceAction,
                                    ),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                QuantityStepper(
                                  count: count,
                                  enabled: canOrder,
                                  onIncrement: () => cart.increment(
                                    entry.item,
                                    shopName: entry.shop.name,
                                  ),
                                  onDecrement: () =>
                                      cart.decrement(entry.item.id),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        s.availableShops,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '(${filteredShops.length})',
                        style: const TextStyle(
                          color: AppTheme.goldDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (filteredShops.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.storefront_outlined,
                            size: 52,
                            color: AppTheme.textDim,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.noShopsFound,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.tryAnotherSearch,
                            style: const TextStyle(color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 168,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final shop = filteredShops[index];
                        final cartItemsFromShop = shop.items.fold<int>(
                          0,
                          (sum, item) => sum + cart.quantityOf(item.id),
                        );
                        return _ShopCard(
                          shop: shop,
                          cartCount: cartItemsFromShop,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ShopMenuScreen(
                                  shop: shop,
                                  onOpenCart: widget.onOpenCart,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: filteredShops.length,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  final ShopModel shop;
  final int cartCount;
  final VoidCallback onTap;

  const _ShopCard({
    required this.shop,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.g900, AppTheme.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Center(
                        child: AppTheme.buildShopIcon(
                          shop.icon,
                          color: AppTheme.goldPale,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            shop.category,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.goldDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (cartCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          gradient: AppTheme.goldGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          s.inCartCount(cartCount),
                          style: const TextStyle(
                            color: AppTheme.primaryDark,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Text(
                    shop.description.isNotEmpty
                        ? shop.description
                        : s.browseMealsHint,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.mealsAvailable(shop.items.length),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textDim,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.viewMenu,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryLight,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 16,
                          color: AppTheme.primaryLight,
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
