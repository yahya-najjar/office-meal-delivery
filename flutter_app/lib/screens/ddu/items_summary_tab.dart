import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/ddu_provider.dart';
import '../../services/order_pdf_service.dart';
import '../../services/pdf_downloader.dart';
import '../../widgets/ssf_chrome.dart';

enum ItemsPrepView { byDepartment, byShop, allItems }

class DepartmentPackItem {
  final String shopName;
  final String itemName;
  final double unitPrice;
  final int totalQuantity;
  final double totalAmount;

  const DepartmentPackItem({
    required this.shopName,
    required this.itemName,
    required this.unitPrice,
    required this.totalQuantity,
    required this.totalAmount,
  });
}

class DepartmentPackShopGroup {
  final String shopName;
  final String shopIcon;
  final int totalQuantity;
  final double totalAmount;
  final List<DepartmentPackItem> items;

  const DepartmentPackShopGroup({
    required this.shopName,
    required this.shopIcon,
    required this.totalQuantity,
    required this.totalAmount,
    required this.items,
  });
}

class DepartmentPackSummary {
  final String departmentName;
  final int totalQuantity;
  final double totalAmount;
  final List<DepartmentPackShopGroup> shops;

  const DepartmentPackSummary({
    required this.departmentName,
    required this.totalQuantity,
    required this.totalAmount,
    required this.shops,
  });
}

/// Aggregates all items in [overview] into clean per-department shop packs
/// without any employee/person details, so the delivery person can ask each
/// shop to pack one bag per department.
List<DepartmentPackSummary> buildDepartmentPacks(
  DduRoundOverview overview, {
  String? shopFilter,
}) {
  final shopIconByName = <String, String>{
    for (final s in overview.byShop) s.shopName: s.shopIcon,
  };

  // deptName -> shopName -> itemKey -> mutable accumulator
  final deptMap = <String, Map<String, Map<String, _PackItemAcc>>>{};

  for (final order in overview.orders) {
    final deptName =
        order.departmentName.trim().isEmpty ? 'عام' : order.departmentName.trim();
    for (final line in order.items) {
      if (shopFilter != null && line.shopName != shopFilter) continue;
      final shopMap = deptMap.putIfAbsent(deptName, () => {});
      final itemMap = shopMap.putIfAbsent(line.shopName, () => {});
      final itemKey = '${line.itemName}@@${line.unitPrice.toStringAsFixed(2)}';
      final acc = itemMap.putIfAbsent(
        itemKey,
        () => _PackItemAcc(
          shopName: line.shopName,
          itemName: line.itemName,
          unitPrice: line.unitPrice,
        ),
      );
      acc.totalQuantity += line.quantity;
      acc.totalAmount += line.lineTotal;
    }
  }

  final deptNames = deptMap.keys.toList()..sort();
  final result = <DepartmentPackSummary>[];

  for (final deptName in deptNames) {
    final shopMap = deptMap[deptName]!;
    final shopNames = shopMap.keys.toList()..sort();
    final shops = <DepartmentPackShopGroup>[];
    int deptQty = 0;
    double deptAmount = 0;

    for (final shopName in shopNames) {
      final items = shopMap[shopName]!.values.map((a) {
        return DepartmentPackItem(
          shopName: a.shopName,
          itemName: a.itemName,
          unitPrice: a.unitPrice,
          totalQuantity: a.totalQuantity,
          totalAmount: a.totalAmount,
        );
      }).toList()
        ..sort((a, b) {
          final qtyCmp = b.totalQuantity.compareTo(a.totalQuantity);
          if (qtyCmp != 0) return qtyCmp;
          return a.itemName.compareTo(b.itemName);
        });

      final shopQty = items.fold<int>(0, (sum, i) => sum + i.totalQuantity);
      final shopAmount = items.fold<double>(0, (sum, i) => sum + i.totalAmount);
      deptQty += shopQty;
      deptAmount += shopAmount;

      shops.add(
        DepartmentPackShopGroup(
          shopName: shopName,
          shopIcon: shopIconByName[shopName] ?? 'restaurant',
          totalQuantity: shopQty,
          totalAmount: shopAmount,
          items: items,
        ),
      );
    }

    if (shops.isNotEmpty) {
      result.add(
        DepartmentPackSummary(
          departmentName: deptName,
          totalQuantity: deptQty,
          totalAmount: deptAmount,
          shops: shops,
        ),
      );
    }
  }

  return result;
}

class _PackItemAcc {
  final String shopName;
  final String itemName;
  final double unitPrice;
  int totalQuantity = 0;
  double totalAmount = 0;

  _PackItemAcc({
    required this.shopName,
    required this.itemName,
    required this.unitPrice,
  });
}

class ItemsSummaryTab extends StatefulWidget {
  final DduRoundOverview overview;

  const ItemsSummaryTab({super.key, required this.overview});

  @override
  State<ItemsSummaryTab> createState() => _ItemsSummaryTabState();
}

class _ItemsSummaryTabState extends State<ItemsSummaryTab> {
  ItemsPrepView _view = ItemsPrepView.byDepartment;
  String? _selectedShopFilter;
  bool _exportingPdf = false;

  Future<void> _downloadPdf(String? effectiveShopFilter) async {
    if (_exportingPdf) return;
    final settings = context.read<AuthProvider>().settings;
    final s = context.trRead;
    setState(() => _exportingPdf = true);
    try {
      final bytes = await OrderPdfService.buildOrderItemsPdf(
        overview: widget.overview,
        settings: settings,
        strings: s,
        view: _view,
        shopFilter: effectiveShopFilter,
      );
      final fileName = OrderPdfService.buildFileName(
        overview: widget.overview,
        view: _view,
        shopFilter: effectiveShopFilter,
      );
      final result = await downloadPdfBytes(bytes, fileName);
      if (mounted) {
        showAppToast(
          context,
          s.pdfSavedMsg(result.savedLocation),
          backgroundColor: AppTheme.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showAppToast(
          context,
          e.toString(),
          backgroundColor: AppTheme.danger,
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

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

    final effectiveShopFilter = (_selectedShopFilter != null &&
            byShop.any((sh) => sh.shopName == _selectedShopFilter))
        ? _selectedShopFilter
        : null;

    final deptPacks = _view == ItemsPrepView.byDepartment
        ? buildDepartmentPacks(widget.overview, shopFilter: effectiveShopFilter)
        : const <DepartmentPackSummary>[];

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
                    _view == ItemsPrepView.byDepartment
                        ? s.shopPrepByDeptSub
                        : s.shopPrepSub,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: SegmentedButton<ItemsPrepView>(
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: ItemsPrepView.byDepartment,
                          label: Text(
                            s.byDepartment,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                        ButtonSegment(
                          value: ItemsPrepView.byShop,
                          label: Text(
                            s.byShop,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                        ButtonSegment(
                          value: ItemsPrepView.allItems,
                          label: Text(
                            s.allItems,
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ],
                      selected: {_view},
                      onSelectionChanged: (sel) =>
                          setState(() => _view = sel.first),
                    ),
                  ),
                  SsfGoldButton(
                    onPressed: _exportingPdf
                        ? null
                        : () => _downloadPdf(effectiveShopFilter),
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_exportingPdf)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.primaryDark,
                            ),
                          )
                        else
                          const Icon(Icons.picture_as_pdf_rounded, size: 18),
                        const SizedBox(width: 6),
                        Text(
                          _exportingPdf ? s.generatingPdf : s.downloadPdf,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (_view == ItemsPrepView.byDepartment && byShop.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(s.all),
                      selected: effectiveShopFilter == null,
                      onSelected: (_) =>
                          setState(() => _selectedShopFilter = null),
                    ),
                  ),
                  ...byShop.map(
                    (sh) => Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        label: Text(sh.shopName),
                        selected: effectiveShopFilter == sh.shopName,
                        onSelected: (_) =>
                            setState(() => _selectedShopFilter = sh.shopName),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          if (_view == ItemsPrepView.byDepartment)
            ...deptPacks.map(
              (dept) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _DepartmentPackCard(
                  pack: dept,
                  settings: settings,
                  showShopHeaders: effectiveShopFilter == null,
                ),
              ),
            )
          else if (_view == ItemsPrepView.byShop)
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

class _DepartmentPackCard extends StatelessWidget {
  final DepartmentPackSummary pack;
  final AppSettings settings;
  final bool showShopHeaders;

  const _DepartmentPackCard({
    required this.pack,
    required this.settings,
    required this.showShopHeaders,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.tr;
    return Card(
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
                  child: const Center(
                    child: Icon(
                      Icons.apartment_rounded,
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
                        pack.departmentName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        s.deptPackTotalsLine(
                          pack.totalQuantity,
                          pack.shops.length,
                        ),
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.headerText.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  settings.formatPrice(pack.totalAmount),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.goldPale,
                  ),
                ),
              ],
            ),
          ),
          for (final shopGroup in pack.shops) ...[
            if (showShopHeaders)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: const BoxDecoration(
                  color: AppTheme.surface2,
                  border: Border(
                    bottom: BorderSide(color: AppTheme.divider),
                  ),
                ),
                child: Row(
                  children: [
                    AppTheme.buildShopIcon(
                      shopGroup.shopIcon,
                      color: AppTheme.primary,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        shopGroup.shopName,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    Text(
                      settings.formatPrice(shopGroup.totalAmount),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.goldDark,
                      ),
                    ),
                  ],
                ),
              ),
            ...shopGroup.items.map(
              (item) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: AppTheme.divider)),
                ),
                child: Row(
                  children: [
                    Container(
                      constraints: const BoxConstraints(minWidth: 48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.goldSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppTheme.gold.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        '${item.totalQuantity}×',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.itemName,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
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
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AggregatedItemTile extends StatelessWidget {
  final AggregatedItem item;
  final AppSettings settings;
  final bool showShopSubtitle;

  const _AggregatedItemTile({
    required this.item,
    required this.settings,
    required this.showShopSubtitle,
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
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          title: Row(
            children: [
              Container(
                constraints: const BoxConstraints(minWidth: 50),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.goldSoft,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppTheme.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  '${item.totalQuantity}×',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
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
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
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
