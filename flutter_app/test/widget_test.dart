import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_delivery_app/config/app_theme.dart';
import 'package:meal_delivery_app/l10n/app_localizations.dart';
import 'package:meal_delivery_app/models/models.dart';
import 'package:meal_delivery_app/providers/auth_provider.dart';
import 'package:meal_delivery_app/providers/cart_provider.dart';
import 'package:meal_delivery_app/providers/ddu_provider.dart';
import 'package:meal_delivery_app/providers/locale_provider.dart';
import 'package:meal_delivery_app/providers/ordering_provider.dart';
import 'package:meal_delivery_app/screens/ddu/items_summary_tab.dart';
import 'package:meal_delivery_app/screens/employee/cart_sheet.dart';
import 'package:meal_delivery_app/services/api_service.dart';
import 'package:meal_delivery_app/services/order_pdf_service.dart';
import 'package:meal_delivery_app/services/socket_service.dart';
import 'package:meal_delivery_app/widgets/quantity_stepper.dart';
import 'package:meal_delivery_app/widgets/ssf_chrome.dart';
import 'package:meal_delivery_app/widgets/status_badges.dart';
import 'package:provider/provider.dart';

void main() {
  test('CartProvider tracks multi-shop items, quantities, and totals', () {
    final cart = CartProvider();
    const pie = MealItem(
      id: 1,
      shopId: 1,
      shopName: 'Golden Bakery',
      name: 'Cheese Pie',
      price: 4.5,
    );
    const sandwich = MealItem(
      id: 2,
      shopId: 2,
      shopName: 'Street Grill',
      name: 'Potato Sandwich',
      price: 4.0,
    );

    cart.increment(pie);
    cart.increment(pie);
    cart.increment(sandwich);

    expect(cart.totalItemCount, 3);
    expect(cart.quantityOf(pie.id), 2);
    expect(cart.totalAmount, 13.0);
    expect(
      cart.entriesByShop.keys,
      containsAll(['Golden Bakery', 'Street Grill']),
    );

    cart.decrement(pie.id);
    expect(cart.quantityOf(pie.id), 1);
    expect(cart.totalAmount, 8.5);

    cart.decrement(pie.id);
    expect(cart.quantityOf(pie.id), 0);
    expect(cart.entries.length, 1);

    // Custom-price item variants stay separate in cart & payload
    const foul = MealItem(
      id: 99,
      shopId: 2,
      shopName: 'ديبو',
      name: 'فول بلبن',
      price: 0,
      isCustomPrice: true,
    );
    cart.addCustomPriceItem(foul, shopName: 'ديبو', customPrice: 50, quantity: 2);
    cart.addCustomPriceItem(foul, shopName: 'ديبو', customPrice: 100, quantity: 1);
    expect(cart.quantityOf(foul.id), 3);
    expect(cart.entriesForItem(foul.id).length, 2);
    expect(cart.totalAmount, 4.0 + 100.0 + 100.0);
    final payload = cart.toOrderItemsPayload();
    expect(payload.any((e) => e['itemId'] == 99 && e['customPrice'] == 50.0), true);
    expect(payload.any((e) => e['itemId'] == 99 && e['customPrice'] == 100.0), true);
  });

  testWidgets('QuantityStepper defaults to Arabic and increments/decrements',
      (tester) async {
    int count = 0;
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.buildTheme(),
          home: StatefulBuilder(
            builder: (_, setState) => Scaffold(
              body: QuantityStepper(
                count: count,
                onIncrement: () => setState(() => count++),
                onDecrement: () => setState(() => count--),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('إضافة'), findsOneWidget);
    await tester.tap(find.text('إضافة'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove_rounded));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets(
      'DepartmentPaymentBadge displays Arabic Full Paid / Not Full Paid states',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => LocaleProvider(),
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.buildTheme(),
          home: const Scaffold(
            body: Column(
              children: [
                DepartmentPaymentBadge(
                  isFullPaid: true,
                  paidUsers: 3,
                  totalUsers: 3,
                ),
                DepartmentPaymentBadge(
                  isFullPaid: false,
                  paidUsers: 1,
                  totalUsers: 3,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('مدفوع بالكامل'), findsOneWidget);
    expect(find.text('غير مكتمل الدفع (1/3)'), findsOneWidget);
  });

  testWidgets('ChipTheme renders readable dark text on unselected chips',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildTheme(),
        home: Scaffold(
          body: Row(
            children: [
              ActionChip(label: const Text('50 ل.س'), onPressed: () {}),
              ChoiceChip(
                label: const Text('الموظفون'),
                selected: false,
                onSelected: (_) {},
              ),
              ChoiceChip(
                label: const Text('الكل'),
                selected: true,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    final actionTextStyle =
        DefaultTextStyle.of(tester.element(find.text('50 ل.س'))).style;
    final unselectedChoiceStyle =
        DefaultTextStyle.of(tester.element(find.text('الموظفون'))).style;
    final selectedChoiceStyle =
        DefaultTextStyle.of(tester.element(find.text('الكل'))).style;

    expect(actionTextStyle.color, AppTheme.primary);
    expect(unselectedChoiceStyle.color, AppTheme.primary);
    expect(selectedChoiceStyle.color, Colors.white);
  });

  testWidgets('showAppToast shows X button and auto-dismisses even with action',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildTheme(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showAppToast(
                ctx,
                'تم إنشاء المستخدم بنجاح',
                backgroundColor: AppTheme.success,
                duration: const Duration(seconds: 2),
                action: SnackBarAction(
                  label: 'نسخ كلمة المرور',
                  onPressed: () {},
                ),
              ),
              child: const Text('Show Toast'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Toast'));
    await tester.pumpAndSettle();

    expect(find.text('تم إنشاء المستخدم بنجاح'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsOneWidget);

    // Wait past duration + dismiss animation: must auto-dismiss!
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('تم إنشاء المستخدم بنجاح'), findsNothing);

    // Show again and verify X close icon dismisses immediately
    await tester.tap(find.text('Show Toast'));
    await tester.pumpAndSettle();
    expect(find.text('تم إنشاء المستخدم بنجاح'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.text('تم إنشاء المستخدم بنجاح'), findsNothing);
  });

  test('buildDepartmentPacks aggregates per department without employee details',
      () {
    final overview = DduRoundOverview(
      round: const OrderingRound(
        id: 1,
        title: 'فطور',
        status: 'open',
        openedAt: '2026-12-15T07:00:00Z',
      ),
      totals: const RoundTotals(
        totalOrders: 3,
        totalItems: 6,
        totalAmount: 550,
        paidAmount: 0,
        unpaidAmount: 550,
        departmentCount: 2,
        fullPaidDepartments: 0,
        notFullPaidDepartments: 2,
      ),
      allItems: const [],
      departments: const [],
      byShop: const [
        ShopAggregatedGroup(
          shopName: 'ديبو',
          shopIcon: 'falafel_wrap',
          totalQuantity: 4,
          totalAmount: 510,
          itemCount: 2,
          preparedCount: 0,
        ),
        ShopAggregatedGroup(
          shopName: 'معجنات ع ذوقك',
          shopIcon: 'local_pizza',
          totalQuantity: 2,
          totalAmount: 40,
          itemCount: 1,
          preparedCount: 0,
        ),
      ],
      orders: const [
        OrderModel(
          id: 1,
          roundId: 1,
          userId: 10,
          userName: 'أحمد علي',
          username: 'ahmad',
          departmentName: 'البرمجة',
          totalAmount: 300,
          isPaid: false,
          createdAt: '2026-12-15T07:05:00Z',
          items: [
            OrderLineItem(
              id: 1,
              shopName: 'ديبو',
              itemName: 'سندويش فلافل',
              unitPrice: 150,
              quantity: 2,
              lineTotal: 300,
            ),
          ],
        ),
        OrderModel(
          id: 2,
          roundId: 1,
          userId: 11,
          userName: 'سارة حسن',
          username: 'sara',
          departmentName: 'البرمجة',
          totalAmount: 190,
          isPaid: false,
          createdAt: '2026-12-15T07:06:00Z',
          items: [
            OrderLineItem(
              id: 2,
              shopName: 'ديبو',
              itemName: 'سندويش فلافل',
              unitPrice: 150,
              quantity: 1,
              lineTotal: 150,
            ),
            OrderLineItem(
              id: 3,
              shopName: 'معجنات ع ذوقك',
              itemName: 'جبنة',
              unitPrice: 20,
              quantity: 2,
              lineTotal: 40,
            ),
          ],
        ),
        OrderModel(
          id: 3,
          roundId: 1,
          userId: 12,
          userName: 'عمر سالم',
          username: 'omar',
          departmentName: 'شبكات',
          totalAmount: 60,
          isPaid: false,
          createdAt: '2026-12-15T07:07:00Z',
          items: [
            OrderLineItem(
              id: 4,
              shopName: 'ديبو',
              itemName: 'فول بلبن (60 ل.س)',
              unitPrice: 60,
              quantity: 1,
              lineTotal: 60,
            ),
          ],
        ),
      ],
    );

    final packs = buildDepartmentPacks(overview);
    expect(packs.length, 2);

    final devPack = packs.firstWhere((p) => p.departmentName == 'البرمجة');
    expect(devPack.totalQuantity, 5);
    expect(devPack.totalAmount, 490);
    expect(devPack.shops.length, 2);
    final devDebo = devPack.shops.firstWhere((s) => s.shopName == 'ديبو');
    expect(devDebo.items.single.itemName, 'سندويش فلافل');
    expect(devDebo.items.single.totalQuantity, 3); // 2 + 1 summed across employees!

    // Filter by single shop
    final pastriesOnly =
        buildDepartmentPacks(overview, shopFilter: 'معجنات ع ذوقك');
    expect(pastriesOnly.length, 1);
    expect(pastriesOnly.single.departmentName, 'البرمجة');
    expect(pastriesOnly.single.shops.single.items.single.totalQuantity, 2);
  });

  testWidgets('ItemsSummaryTab defaults to By Department without employee names',
      (tester) async {
    final api = ApiService();
    final socket = SocketService();
    final overview = DduRoundOverview(
      round: const OrderingRound(
        id: 1,
        title: 'فطور',
        status: 'open',
        openedAt: '2026-12-15T07:00:00Z',
      ),
      totals: const RoundTotals(
        totalOrders: 1,
        totalItems: 3,
        totalAmount: 450,
        paidAmount: 0,
        unpaidAmount: 450,
        departmentCount: 1,
        fullPaidDepartments: 0,
        notFullPaidDepartments: 1,
      ),
      departments: const [],
      allItems: const [
        AggregatedItem(
          shopName: 'ديبو',
          itemName: 'سندويش فلافل',
          totalQuantity: 3,
          totalAmount: 450,
          unitPrice: 150,
          isPrepared: false,
          breakdown: [
            AggregatedItemBreakdown(
              orderId: 1,
              departmentName: 'البرمجة',
              userName: 'أحمد علي',
              quantity: 3,
            ),
          ],
        ),
      ],
      byShop: const [
        ShopAggregatedGroup(
          shopName: 'ديبو',
          shopIcon: 'falafel_wrap',
          totalQuantity: 3,
          totalAmount: 450,
          itemCount: 1,
          preparedCount: 0,
          items: [
            AggregatedItem(
              shopName: 'ديبو',
              itemName: 'سندويش فلافل',
              totalQuantity: 3,
              totalAmount: 450,
              unitPrice: 150,
              isPrepared: false,
            ),
          ],
        ),
      ],
      orders: const [
        OrderModel(
          id: 1,
          roundId: 1,
          userId: 10,
          userName: 'أحمد علي',
          username: 'ahmad',
          departmentName: 'البرمجة',
          totalAmount: 450,
          isPaid: false,
          createdAt: '2026-12-15T07:05:00Z',
          items: [
            OrderLineItem(
              id: 1,
              shopName: 'ديبو',
              itemName: 'سندويش فلافل',
              unitPrice: 150,
              quantity: 3,
              lineTotal: 450,
            ),
          ],
        ),
      ],
    );

    final auth = AuthProvider(api: api, socket: socket);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) => DduProvider(api: api, socket: socket, auth: auth),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          theme: AppTheme.buildTheme(),
          home: Scaffold(body: ItemsSummaryTab(overview: overview)),
        ),
      ),
    );

    expect(find.text('حسب القسم'), findsOneWidget);
    expect(find.text('تحميل PDF'), findsOneWidget);
    expect(find.byIcon(Icons.picture_as_pdf_rounded), findsOneWidget);
    expect(find.text('البرمجة'), findsOneWidget);
    expect(find.text('سندويش فلافل'), findsOneWidget);
    expect(find.text('3×'), findsOneWidget);
    // Employee names must NOT appear in By Department pack view!
    expect(find.textContaining('أحمد علي'), findsNothing);
  });

  testWidgets('CartSheet keeps submit button above Android bottom navigation bar',
      (tester) async {
    final api = ApiService();
    final socket = SocketService();
    final cart = CartProvider();
    cart.increment(
      const MealItem(
        id: 1,
        shopId: 1,
        shopName: 'معجنات ع ذوقك',
        name: 'مرتديلا',
        price: 50,
      ),
    );

    const screenSize = Size(390, 800);
    const navBarHeight = 48.0;

    final auth = AuthProvider(api: api, socket: socket);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(
            create: (_) =>
                OrderingProvider(api: api, socket: socket, auth: auth),
          ),
          ChangeNotifierProvider.value(value: cart),
        ],
        child: MediaQuery(
          data: const MediaQueryData(
            size: screenSize,
            padding: EdgeInsets.only(bottom: navBarHeight),
            viewPadding: EdgeInsets.only(bottom: navBarHeight),
          ),
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.buildTheme(),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: CartSheet(),
              ),
            ),
          ),
        ),
      ),
    );

    final submitFinder = find.byType(SsfGoldButton);
    expect(submitFinder, findsOneWidget);
    final buttonRect = tester.getRect(submitFinder);
    // Button's bottom edge must sit clearly above the 48px Android nav bar!
    expect(
      buttonRect.bottom,
      lessThanOrEqualTo(screenSize.height - navBarHeight - 12),
    );
  });

  test('OrderPdfService generates valid multi-page Arabic & English PDFs',
      () async {
    final regBytes = File('assets/fonts/Tajawal-Regular.ttf').readAsBytesSync();
    final boldBytes = File('assets/fonts/Tajawal-Bold.ttf').readAsBytesSync();
    final regData = ByteData.sublistView(regBytes);
    final boldData = ByteData.sublistView(boldBytes);

    final manyItems = List.generate(
      40,
      (i) => OrderLineItem(
        id: i + 1,
        shopName: i.isEven ? 'ديبو' : 'معجنات ع ذوقك',
        itemName: i.isEven ? 'سندويش فلافل #$i' : 'جبنة #$i',
        unitPrice: i.isEven ? 150 : 20,
        quantity: (i % 4) + 1,
        lineTotal: (i.isEven ? 150 : 20) * ((i % 4) + 1),
      ),
    );
    final aggItems = manyItems
        .map(
          (l) => AggregatedItem(
            shopName: l.shopName,
            itemName: l.itemName,
            totalQuantity: l.quantity,
            totalAmount: l.lineTotal,
            unitPrice: l.unitPrice,
            isPrepared: false,
          ),
        )
        .toList();

    final overview = DduRoundOverview(
      round: const OrderingRound(
        id: 7,
        title: 'فطور - ديسمبر ١٦',
        status: 'open',
        notes: 'تُغلق الطلبات الساعة 10:30',
        openedAt: '2026-12-16T07:00:00Z',
      ),
      totals: const RoundTotals(
        totalOrders: 2,
        totalItems: 100,
        totalAmount: 8500,
        paidAmount: 0,
        unpaidAmount: 8500,
        departmentCount: 2,
        fullPaidDepartments: 0,
        notFullPaidDepartments: 2,
      ),
      allItems: aggItems,
      byShop: [
        ShopAggregatedGroup(
          shopName: 'ديبو',
          shopPhone: '0911111111',
          shopIcon: 'falafel_wrap',
          totalQuantity: 50,
          totalAmount: 7500,
          itemCount: 20,
          preparedCount: 0,
          items: aggItems.where((e) => e.shopName == 'ديبو').toList(),
        ),
        ShopAggregatedGroup(
          shopName: 'معجنات ع ذوقك',
          shopIcon: 'local_pizza',
          totalQuantity: 50,
          totalAmount: 1000,
          itemCount: 20,
          preparedCount: 0,
          items: aggItems.where((e) => e.shopName == 'معجنات ع ذوقك').toList(),
        ),
      ],
      departments: const [],
      orders: [
        OrderModel(
          id: 1,
          roundId: 7,
          userId: 1,
          userName: 'أحمد علي',
          username: 'ahmad',
          departmentName: 'البرمجة',
          totalAmount: 4250,
          isPaid: false,
          createdAt: '2026-12-16T07:05:00Z',
          items: manyItems.sublist(0, 20),
        ),
        OrderModel(
          id: 2,
          roundId: 7,
          userId: 2,
          userName: 'سارة حسن',
          username: 'sara',
          departmentName: 'شبكات',
          totalAmount: 4250,
          isPaid: false,
          createdAt: '2026-12-16T07:06:00Z',
          items: manyItems.sublist(20),
        ),
      ],
    );

    const settings = AppSettings(
      appName: 'بوابة طلبات الوجبات',
      currency: 'ل.س ',
    );

    for (final isAr in [true, false]) {
      for (final view in ItemsPrepView.values) {
        final pdfBytes = await OrderPdfService.buildOrderItemsPdf(
          overview: overview,
          settings: settings,
          strings: AppStrings(isAr),
          view: view,
          regularFontData: regData,
          boldFontData: boldData,
        );
        expect(pdfBytes.length, greaterThan(2000));
        // Must start with valid PDF magic header "%PDF-"
        expect(String.fromCharCodes(pdfBytes.sublist(0, 5)), '%PDF-');
      }
    }
  });
}
