import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meal_delivery_app/config/app_theme.dart';
import 'package:meal_delivery_app/models/models.dart';
import 'package:meal_delivery_app/providers/cart_provider.dart';
import 'package:meal_delivery_app/providers/locale_provider.dart';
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
}
