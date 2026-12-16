import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../l10n/app_localizations.dart';
import '../models/models.dart';
import '../screens/ddu/items_summary_tab.dart';

/// Builds a print-ready Arabic/English PDF of the order items in [overview],
/// matching the active shop preparation view ([ItemsPrepView.byDepartment],
/// [ItemsPrepView.byShop], or [ItemsPrepView.allItems]) and optional [shopFilter].
///
/// All section rows are emitted as top-level children of [pw.MultiPage] so even
/// very large rounds with dozens of items paginate cleanly without overflow.
class OrderPdfService {
  static final PdfColor _primary = PdfColor.fromInt(0xFF064239);
  static final PdfColor _primaryDark = PdfColor.fromInt(0xFF052523);
  static final PdfColor _gold = PdfColor.fromInt(0xFFB9A87B);
  static final PdfColor _goldPale = PdfColor.fromInt(0xFFE8D9B0);
  static final PdfColor _goldSoft = PdfColor.fromInt(0xFFF6F1E4);
  static final PdfColor _goldDark = PdfColor.fromInt(0xFF7B6C46);
  static final PdfColor _surface2 = PdfColor.fromInt(0xFFF4F8F7);
  static final PdfColor _border = PdfColor.fromInt(0xFFD6E0DD);
  static final PdfColor _textPrimary = PdfColor.fromInt(0xFF0E1F1D);
  static final PdfColor _textSecondary = PdfColor.fromInt(0xFF4A5E58);

  static Future<Uint8List> buildOrderItemsPdf({
    required DduRoundOverview overview,
    required AppSettings settings,
    required AppStrings strings,
    required ItemsPrepView view,
    String? shopFilter,
    ByteData? regularFontData,
    ByteData? boldFontData,
  }) async {
    final regData = regularFontData ??
        await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final boldData =
        boldFontData ?? await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');

    final regularFont = pw.Font.ttf(regData);
    final boldFont = pw.Font.ttf(boldData);
    final isAr = strings.isAr;
    final textDir = isAr ? pw.TextDirection.rtl : pw.TextDirection.ltr;

    final effectiveShopFilter = (view == ItemsPrepView.byDepartment &&
            shopFilter != null &&
            overview.byShop.any((s) => s.shopName == shopFilter))
        ? shopFilter
        : null;

    final deptPacks = view == ItemsPrepView.byDepartment
        ? buildDepartmentPacks(overview, shopFilter: effectiveShopFilter)
        : const <DepartmentPackSummary>[];

    final nowStr = DateFormat('yyyy/MM/dd  HH:mm').format(DateTime.now());
    final modeLabel = switch (view) {
      ItemsPrepView.byDepartment => effectiveShopFilter != null
          ? '${strings.byDepartment} — $effectiveShopFilter'
          : strings.byDepartment,
      ItemsPrepView.byShop => strings.byShop,
      ItemsPrepView.allItems => strings.allItems,
    };

    final totalQty = view == ItemsPrepView.byDepartment
        ? deptPacks.fold<int>(0, (sum, p) => sum + p.totalQuantity)
        : overview.totals.totalItems;
    final totalAmount = view == ItemsPrepView.byDepartment
        ? deptPacks.fold<double>(0, (sum, p) => sum + p.totalAmount)
        : overview.totals.totalAmount;
    final groupCount = switch (view) {
      ItemsPrepView.byDepartment => deptPacks.length,
      ItemsPrepView.byShop => overview.byShop.length,
      ItemsPrepView.allItems => overview.allItems.length,
    };
    final groupLabel = switch (view) {
      ItemsPrepView.byDepartment => strings.navDepartments,
      ItemsPrepView.byShop => strings.navShops,
      ItemsPrepView.allItems => strings.allItems,
    };

    final doc = pw.Document(
      title: '${strings.shopPrepTitle} - ${overview.round.title}',
      author: settings.appName,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(26, 26, 26, 30),
        textDirection: textDir,
        theme: pw.ThemeData.withFont(
          base: regularFont,
          bold: boldFont,
        ),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.only(bottom: 6),
                decoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: _border, width: 0.8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '${strings.shopPrepTitle} — ${overview.round.title}',
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                        color: _primary,
                      ),
                    ),
                    pw.Text(
                      modeLabel,
                      style: pw.TextStyle(fontSize: 9, color: _textSecondary),
                    ),
                  ],
                ),
              ),
        footer: (ctx) => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.only(top: 6),
          decoration: pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: _border, width: 0.8),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                nowStr,
                textDirection: pw.TextDirection.ltr,
                style: pw.TextStyle(fontSize: 8.5, color: _textSecondary),
              ),
              pw.Text(
                isAr
                    ? 'صفحة ${ctx.pageNumber} من ${ctx.pagesCount}'
                    : 'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
                style: pw.TextStyle(fontSize: 8.5, color: _textSecondary),
              ),
            ],
          ),
        ),
        build: (_) => [
          // Sovereign Emerald top banner
          pw.Container(
            decoration: pw.BoxDecoration(
              color: _primaryDark,
              borderRadius: pw.BorderRadius.circular(10),
              border: pw.Border.all(color: _gold, width: 1),
            ),
            padding: const pw.EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            strings.shopPrepTitle,
                            style: pw.TextStyle(
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.white,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            overview.round.title,
                            style: pw.TextStyle(
                              fontSize: 12.5,
                              fontWeight: pw.FontWeight.bold,
                              color: _goldPale,
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: pw.BoxDecoration(
                        color: _gold,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Text(
                        modeLabel,
                        style: pw.TextStyle(
                          fontSize: 10.5,
                          fontWeight: pw.FontWeight.bold,
                          color: _primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                if (overview.round.notes.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.Text(
                    overview.round.notes,
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      color: PdfColor.fromInt(0xFFD6E3DF),
                    ),
                  ),
                ],
              ],
            ),
          ),

          pw.SizedBox(height: 12),

          // Summary metrics strip
          pw.Row(
            children: [
              pw.Expanded(
                child: _metricBox(
                  strings.metricTotalItems,
                  '$totalQty',
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _metricBox(
                  groupLabel,
                  '$groupCount',
                ),
              ),
              pw.SizedBox(width: 8),
              pw.Expanded(
                child: _metricBox(
                  strings.total,
                  settings.formatPrice(totalAmount),
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 14),

          if (view == ItemsPrepView.byDepartment)
            ...deptPacks.expand(
              (pack) => [
                ..._buildDepartmentPackWidgets(
                  pack: pack,
                  settings: settings,
                  strings: strings,
                  isAr: isAr,
                  showShopHeaders: effectiveShopFilter == null,
                ),
                pw.SizedBox(height: 12),
              ],
            )
          else if (view == ItemsPrepView.byShop)
            ...overview.byShop.expand(
              (shopGroup) => [
                ..._buildShopGroupWidgets(
                  shopGroup: shopGroup,
                  settings: settings,
                  strings: strings,
                  isAr: isAr,
                ),
                pw.SizedBox(height: 12),
              ],
            )
          else
            ..._buildAllItemsWidgets(
              items: overview.allItems,
              settings: settings,
              strings: strings,
              isAr: isAr,
            ),
        ],
      ),
    );

    return doc.save();
  }

  static String buildFileName({
    required DduRoundOverview overview,
    required ItemsPrepView view,
    String? shopFilter,
  }) {
    final mode = switch (view) {
      ItemsPrepView.byDepartment => 'by-department',
      ItemsPrepView.byShop => 'by-shop',
      ItemsPrepView.allItems => 'all-items',
    };
    final stamp = DateFormat('yyyyMMdd-HHmm').format(DateTime.now());
    final shopPart = (shopFilter != null && shopFilter.trim().isNotEmpty)
        ? '-shop'
        : '';
    return 'meal-orders-round-${overview.round.id}-$mode$shopPart-$stamp.pdf';
  }

  static pw.Widget _metricBox(String label, String value) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: pw.BoxDecoration(
        color: _surface2,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _border, width: 0.8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9,
              color: _textSecondary,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
        ],
      ),
    );
  }

  static List<pw.Widget> _buildDepartmentPackWidgets({
    required DepartmentPackSummary pack,
    required AppSettings settings,
    required AppStrings strings,
    required bool isAr,
    required bool showShopHeaders,
  }) {
    final widgets = <pw.Widget>[
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: pw.BoxDecoration(
              color: _primary,
              borderRadius: const pw.BorderRadius.vertical(
                top: pw.Radius.circular(7),
              ),
              border: pw.Border.all(color: _primary, width: 0.8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        pack.departmentName,
                        style: pw.TextStyle(
                          fontSize: 13.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        strings.deptPackTotalsLine(
                          pack.totalQuantity,
                          pack.shops.length,
                        ),
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          color: PdfColor.fromInt(0xFFD9E6E2),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Text(
                  settings.formatPrice(pack.totalAmount),
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: _goldPale,
                  ),
                ),
              ],
            ),
          ),
          _itemRow(
            isAr: isAr,
            isHeader: true,
            qtyText: strings.quantityLabel,
            itemText: strings.pdfItemCol,
            totalText: strings.total,
            bgColor: _surface2,
          ),
        ],
      ),
    ];

    for (var sIdx = 0; sIdx < pack.shops.length; sIdx++) {
      final shopGroup = pack.shops[sIdx];
      final isLastShop = sIdx == pack.shops.length - 1;
      if (showShopHeaders) {
        widgets.add(
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: pw.BoxDecoration(
              color: _goldSoft,
              border: pw.Border(
                left: pw.BorderSide(color: _border, width: 0.8),
                right: pw.BorderSide(color: _border, width: 0.8),
                top: pw.BorderSide(color: _border, width: 0.6),
                bottom: pw.BorderSide(color: _border, width: 0.6),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  shopGroup.shopName,
                  style: pw.TextStyle(
                    fontSize: 10.5,
                    fontWeight: pw.FontWeight.bold,
                    color: _primary,
                  ),
                ),
                pw.Text(
                  settings.formatPrice(shopGroup.totalAmount),
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: _goldDark,
                  ),
                ),
              ],
            ),
          ),
        );
      }
      for (var i = 0; i < shopGroup.items.length; i++) {
        final isLastRow = isLastShop && i == shopGroup.items.length - 1;
        widgets.add(
          _itemRow(
            isAr: isAr,
            isHeader: false,
            qtyText: '${shopGroup.items[i].totalQuantity}×',
            itemText: shopGroup.items[i].itemName,
            totalText: settings.formatPrice(shopGroup.items[i].totalAmount),
            bgColor: i.isOdd ? _surface2 : PdfColors.white,
            isLastRow: isLastRow,
          ),
        );
      }
    }

    return widgets;
  }

  static List<pw.Widget> _buildShopGroupWidgets({
    required ShopAggregatedGroup shopGroup,
    required AppSettings settings,
    required AppStrings strings,
    required bool isAr,
  }) {
    final widgets = <pw.Widget>[
      pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: pw.BoxDecoration(
              color: _primary,
              borderRadius: const pw.BorderRadius.vertical(
                top: pw.Radius.circular(7),
              ),
              border: pw.Border.all(color: _primary, width: 0.8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        shopGroup.shopName,
                        style: pw.TextStyle(
                          fontSize: 13.5,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.white,
                        ),
                      ),
                      pw.Text(
                        strings.shopTotalsLine(
                          shopGroup.totalQuantity,
                          shopGroup.shopPhone,
                        ),
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          color: PdfColor.fromInt(0xFFD9E6E2),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Text(
                  settings.formatPrice(shopGroup.totalAmount),
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: _goldPale,
                  ),
                ),
              ],
            ),
          ),
          _itemRow(
            isAr: isAr,
            isHeader: true,
            qtyText: strings.quantityLabel,
            itemText: strings.pdfItemCol,
            totalText: strings.total,
            bgColor: _surface2,
          ),
        ],
      ),
    ];

    for (var i = 0; i < shopGroup.items.length; i++) {
      widgets.add(
        _itemRow(
          isAr: isAr,
          isHeader: false,
          qtyText: '${shopGroup.items[i].totalQuantity}×',
          itemText: shopGroup.items[i].itemName,
          totalText: settings.formatPrice(shopGroup.items[i].totalAmount),
          bgColor: i.isOdd ? _surface2 : PdfColors.white,
          isLastRow: i == shopGroup.items.length - 1,
        ),
      );
    }

    return widgets;
  }

  static List<pw.Widget> _buildAllItemsWidgets({
    required List<AggregatedItem> items,
    required AppSettings settings,
    required AppStrings strings,
    required bool isAr,
  }) {
    final widgets = <pw.Widget>[
      _itemRow(
        isAr: isAr,
        isHeader: true,
        qtyText: strings.quantityLabel,
        itemText: strings.pdfItemCol,
        shopText: strings.pdfShopCol,
        totalText: strings.total,
        bgColor: _primary,
        headerOnDark: true,
        isFirstRounded: true,
      ),
    ];

    for (var i = 0; i < items.length; i++) {
      widgets.add(
        _itemRow(
          isAr: isAr,
          isHeader: false,
          qtyText: '${items[i].totalQuantity}×',
          itemText: items[i].itemName,
          shopText: items[i].shopName,
          totalText: settings.formatPrice(items[i].totalAmount),
          bgColor: i.isOdd ? _surface2 : PdfColors.white,
          isLastRow: i == items.length - 1,
        ),
      );
    }

    return widgets;
  }

  static pw.Widget _itemRow({
    required bool isAr,
    required bool isHeader,
    required String qtyText,
    required String itemText,
    String? shopText,
    required String totalText,
    required PdfColor bgColor,
    bool headerOnDark = false,
    bool isFirstRounded = false,
    bool isLastRow = false,
  }) {
    final textColor = headerOnDark
        ? PdfColors.white
        : (isHeader ? _textSecondary : _textPrimary);

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: pw.BoxDecoration(
        color: bgColor,
        borderRadius: isFirstRounded
            ? const pw.BorderRadius.vertical(top: pw.Radius.circular(7))
            : null,
        border: isFirstRounded
            ? pw.Border.all(color: _primary, width: 0.8)
            : pw.Border(
                left: pw.BorderSide(color: _border, width: 0.8),
                right: pw.BorderSide(color: _border, width: 0.8),
                top: pw.BorderSide(color: _border, width: 0.5),
                bottom: isLastRow
                    ? pw.BorderSide(color: _border, width: 0.8)
                    : pw.BorderSide.none,
              ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Container(
            width: 48,
            alignment: pw.Alignment.center,
            padding: isHeader
                ? pw.EdgeInsets.zero
                : const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: isHeader
                ? null
                : pw.BoxDecoration(
                    color: _goldSoft,
                    borderRadius: pw.BorderRadius.circular(5),
                    border: pw.Border.all(color: _gold, width: 0.6),
                  ),
            child: pw.Text(
              qtyText,
              style: pw.TextStyle(
                fontSize: isHeader ? 9.5 : 11.5,
                fontWeight: pw.FontWeight.bold,
                color: isHeader ? textColor : _primary,
              ),
            ),
          ),
          pw.SizedBox(width: 10),
          pw.Expanded(
            flex: 4,
            child: pw.Text(
              itemText,
              style: pw.TextStyle(
                fontSize: isHeader ? 9.5 : 11.5,
                fontWeight: pw.FontWeight.bold,
                color: textColor,
              ),
            ),
          ),
          if (shopText != null) ...[
            pw.SizedBox(width: 8),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                shopText,
                style: pw.TextStyle(
                  fontSize: isHeader ? 9.5 : 10,
                  fontWeight:
                      isHeader ? pw.FontWeight.bold : pw.FontWeight.normal,
                  color: headerOnDark ? PdfColors.white : _textSecondary,
                ),
              ),
            ),
          ],
          pw.SizedBox(width: 8),
          pw.Container(
            width: 82,
            alignment:
                isAr ? pw.Alignment.centerLeft : pw.Alignment.centerRight,
            child: pw.Text(
              totalText,
              style: pw.TextStyle(
                fontSize: isHeader ? 9.5 : 11,
                fontWeight: pw.FontWeight.bold,
                color: headerOnDark
                    ? _goldPale
                    : (isHeader ? _textSecondary : _primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
