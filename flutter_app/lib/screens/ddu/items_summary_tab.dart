import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';

class ItemsSummaryTab extends StatefulWidget {
  final DduRoundOverview overview;

  const ItemsSummaryTab({super.key, required this.overview});

  @override
  State<ItemsSummaryTab> createState() => _ItemsSummaryTabState();
}

class _ItemsSummaryTabState extends State<ItemsSummaryTab> {
  bool _groupByShop = true;

  @override
  Widget build(BuildContext context) {
    final ddu = context.read<DduProvider>();
    final settings = context.watch<AuthProvider>().settings;
    final s = context.tr;
    final allItems = widget.overview.allItems;
    final byShop = widget.overview.byShop;

    if (allItems.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ddu.refreshSelectedRound(),
        child: ListView(
          children: [
            const SizedBox(height: 110),
            const Icon(
              Icons.shopping_basket_outlined,
              size: 56,
              color: AppTheme.textDim,
            ),
            const SizedBox(height: 12),
            Text(
              s.noItemsInRound,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                s.noItemsInRoundSub,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ddu.refreshSelectedRound(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.shopPrepTitle,
                    style: const TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  Text(
                    s.shopPrepSub,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: true, label: Text(s.byShop)),
                  ButtonSegment(value: false, label: Text(s.allItems)),
                ],
                selected: {_groupByShop},
                onSelectionChanged: (sel) =>
                    setState(() => _groupByShop = sel.first),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_groupByShop)
            ...byShop.map(
              (shopGroup) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppTheme.g900, AppTheme.primary],
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: AppTheme.goldGradient,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: Center(
                                child: AppTheme.buildShopIcon(
                                  shopGroup.shopIcon,
                                  color: AppTheme.primaryDark,
                                  size: 22,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    shopGroup.shopName,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                  Text(
                                    s.shopTotalsLine(
                                      shopGroup.totalQuantity,
                                      shopGroup.preparedCount,
                                      shopGroup.itemCount,
                                      shopGroup.shopPhone,
                                    ),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppTheme.headerText
                                          .withValues(alpha: 0.8),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              settings.formatPrice(shopGroup.totalAmount),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.goldPale,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...shopGroup.items.map(
                        (item) => _AggregatedItemTile(
                          item: item,
                          settings: settings,
                          showShopSubtitle: false,
                          onTogglePrepared: (val) => ddu.toggleItemPrepared(
                            shopName: item.shopName,
                            itemName: item.itemName,
                            isPrepared: val,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: allItems
                    .map(
                      (item) => _AggregatedItemTile(
                        item: item,
                        settings: settings,
                        showShopSubtitle: true,
                        onTogglePrepared: (val) => ddu.toggleItemPrepared(
                          shopName: item.shopName,
                          itemName: item.itemName,
                          isPrepared: val,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }
}

class _AggregatedItemTile extends StatelessWidget {
  final AggregatedItem item;
  final AppSettings settings;
  final bool showShopSubtitle;
  final ValueChanged<bool> onTogglePrepared;

  const _AggregatedItemTile({
    required this.item,
    required this.settings,
    required this.showShopSubtitle,
    required this.onTogglePrepared,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.divider)),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Checkbox(
            value: item.isPrepared,
            activeColor: AppTheme.success,
            onChanged: (v) => onTogglePrepared(v ?? false),
          ),
          title: Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 50),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: item.isPrepared
                      ? AppTheme.successBg
                      : AppTheme.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: item.isPrepared
                        ? AppTheme.success.withValues(alpha: 0.35)
                        : AppTheme.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '${item.totalQuantity}×',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: item.isPrepared
                        ? AppTheme.success
                        : AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.itemName,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        decoration: item.isPrepared
                            ? TextDecoration.lineThrough
                            : null,
                        color: item.isPrepared
                            ? AppTheme.textDim
                            : AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      showShopSubtitle
                          ? '${item.shopName} • ${s.ordersAcrossDepts(item.breakdown.length)}'
                          : s.ordersAcrossDepts(item.breakdown.length),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                settings.formatPrice(item.totalAmount),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: AppTheme.primary,
                ),
              ),
            ],
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surface2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.deptBreakdown,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...item.breakdown.map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          Text(
                            '${b.quantity}×',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppTheme.goldDark,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${b.departmentName} — ${b.userName}${b.notes.isNotEmpty ? '  (${b.notes})' : ''}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
