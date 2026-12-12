import 'package:customer_app/features/orders/data/orders_mock_data.dart';
import 'package:customer_app/features/orders/presentation/orders_screen.dart';
import 'package:customer_app/features/orders/presentation/widgets/orders_shared_widgets.dart';
import 'package:customer_app/features/orders/presentation/widgets/past_orders_widgets.dart';
import 'package:customer_app/features/orders/presentation/widgets/rate_order_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('orders screen shows Gloxal categories and store cards', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(tester, home: const OrdersScreen());
    await tester.pump();

    expect(find.text('My Orders'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Delivery'), findsOneWidget);
    expect(find.text('Pickup'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Food'), findsOneWidget);
    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Shiv Electronics'), findsWidgets);
    expect(find.text('Fresh Mart'), findsWidgets);
    expect(find.text('home delivery'), findsWidgets);
    expect(find.text('Your order is out for delivery'), findsOneWidget);
  });

  testWidgets('orders header back button sits near the leading edge', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: OrdersHeader(onBack: () {})),
      ),
    );
    await tester.pump();

    final backLeft = tester.getTopLeft(find.byTooltip('Back')).dx;
    expect(backLeft, closeTo(4, 1));
  });

  testWidgets('bookings tab shows service shops only', (tester) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(tester, home: const OrdersScreen());
    await tester.pump();

    await tester.drag(
      find.byKey(const Key('orders-category-tabs')),
      const Offset(-180, 0),
    );
    await tester.pump();
    await tester.tap(find.text('Bookings'));
    await tester.pump();

    expect(find.text('Maa Tailors'), findsOneWidget);
    expect(find.text('Style Studio'), findsOneWidget);
    expect(find.text('service booking'), findsWidgets);
    expect(find.text('Fresh Mart'), findsNothing);
    expect(find.text('City Pharmacy'), findsNothing);
  });

  testWidgets(
    'reviewed and cancelled orders hide Rate and center Order Again',
    (tester) async {
      await setPhoneSize(tester);
      final reviewed = OrdersMockData.pastOrders.firstWhere(
        (order) => order.id == 'past-shiv',
      );
      final cancelled = OrdersMockData.pastOrders.firstWhere(
        (order) => order.id == 'past-spicy',
      );

      await pumpCustomerMaterialApp(
        tester,
        home: Scaffold(
          body: CustomScrollView(
            slivers: [
              PastOrdersList(orders: [reviewed, cancelled]),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Rate Order'), findsNothing);
      expect(find.text('Order Again'), findsNWidgets(2));
      expect(
        tester.getCenter(find.text('Order Again').first).dx,
        closeTo(195, 24),
      );
    },
  );

  testWidgets('Rate Order opens a review sheet instead of details', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final order = OrdersMockData.pastOrders.firstWhere(
      (item) => item.id == 'past-dhaba',
    );

    await pumpCustomerMaterialApp(
      tester,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: CustomScrollView(
              slivers: [
                PastOrdersList(
                  orders: [order],
                  onRate: (selected) => showRateOrderSheet(
                    context,
                    orderId: selected.id,
                    storeName: selected.storeName,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    await tester.pump();

    expect(find.text('Rate Order'), findsOneWidget);
    await tester.tap(find.text('Rate Order'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('rate-order-sheet')), findsOneWidget);
    expect(find.text('Submit review'), findsOneWidget);
    expect(find.text('Order Id: NZ48102'), findsNothing);

    await tester.tap(find.byKey(const Key('rate-order-sheet-star-5')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('rate-order-sheet-comment')),
      'Nice pickup',
    );
    await tester.tap(find.byKey(const Key('rate-order-sheet-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('rate-order-sheet')), findsNothing);
    expect(find.text('Rate Order'), findsNothing);
    expect(find.text('Thank you for your review'), findsOneWidget);
  });
}
