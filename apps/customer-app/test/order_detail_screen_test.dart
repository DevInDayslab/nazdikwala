import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/orders/application/orders_provider.dart';
import 'package:customer_app/features/orders/data/orders_mock_data.dart';
import 'package:customer_app/features/orders/data/orders_models.dart';
import 'package:customer_app/features/orders/presentation/order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  setUp(() {
    AppConfig.useApiOverride = false;
  });
  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  testWidgets('order details show shop ID, bill and items', (tester) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'past-dhaba'),
    );
    await tester.pump();

    expect(find.text('Punjabi Dhaba'), findsWidgets);
    expect(find.text('Order Id: NZ48102'), findsOneWidget);
    expect(find.text('Gloxal ID: NW-PD-4412'), findsOneWidget);
    expect(find.text('Order Delivered'), findsOneWidget);
    expect(find.textContaining('Dal Makhani Thali'), findsOneWidget);
    expect(find.textContaining('Butter Naan'), findsOneWidget);
    expect(find.text('Shop delivery'), findsOneWidget);
    expect(find.textContaining('Paid via Razorpay'), findsOneWidget);
    expect(find.text('Reorder'), findsOneWidget);
    expect(find.textContaining('Free Delivery'), findsOneWidget);
  });

  testWidgets('pickup order shows Gloxal ID and self pickup', (tester) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'past-pharmacy'),
    );
    await tester.pump();

    expect(find.text('City Pharmacy'), findsWidgets);
    expect(find.text('Gloxal ID: NW-CP-0901'), findsOneWidget);
    expect(find.text('Self pickup'), findsOneWidget);
    expect(find.text('Order Picked Up'), findsOneWidget);
  });

  testWidgets('unknown order shows empty state', (tester) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'missing'),
    );
    await tester.pump();

    expect(find.text('Order not found'), findsOneWidget);
  });

  testWidgets('order rating stays on the detail page until submitted', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: OrderDetailScreen(orderId: 'past-dhaba'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Tap to rate this order'), findsOneWidget);
    expect(find.text('Rate Your Order'), findsNothing);

    await tester.tap(find.byKey(const Key('order-rate-star-5')));
    await tester.pump();

    expect(find.text('Rate Your Order'), findsNothing);
    expect(find.byKey(const Key('order-rate-comment')), findsOneWidget);
    expect(find.byKey(const Key('order-rate-submit')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('order-rate-comment')),
      'Great food',
    );
    await tester.tap(find.byKey(const Key('order-rate-submit')));
    await tester.pump();

    expect(find.text('Tap to rate this order'), findsNothing);
    expect(find.byKey(const Key('order-rate-submit')), findsNothing);
    expect(find.byKey(const Key('order-rate-star-5')), findsNothing);

    final review = container.read(ordersProvider).reviewFor('past-dhaba');
    expect(review?.rating, 5);
    expect(review?.comment, 'Great food');

    container.dispose();
  });

  testWidgets('already rated order hides rating on the detail page', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'past-shiv'),
    );
    await tester.pump();

    expect(find.text('Tap to rate this order'), findsNothing);
    expect(find.byKey(const Key('order-rate-star-1')), findsNothing);
    expect(find.byKey(const Key('order-rate-submit')), findsNothing);
  });

  testWidgets('cancellable order enables Cancel and asks for confirmation', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'order-groceries'),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('order-cancel-button')),
      200,
    );

    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('order-cancel-button')),
    );
    expect(button.onPressed, isNotNull);
    expect(find.byKey(const Key('order-cancel-blocked-reason')), findsNothing);

    await tester.ensureVisible(find.byKey(const Key('order-cancel-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('order-cancel-button')));
    await tester.pumpAndSettle();
    expect(find.text('Cancel this order?'), findsOneWidget);
  });

  testWidgets('non-cancellable order shows disabled Cancel with a reason', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'order-ac'),
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('order-cancel-button')),
      200,
    );

    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('order-cancel-button')),
    );
    expect(button.onPressed, isNull);
    expect(find.text('This order is already out for delivery'), findsOneWidget);
  });

  testWidgets('pending Razorpay order shows Pay now', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    final order = OrdersMockData.detailFor('order-razorpay-pending')!;
    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'order-razorpay-pending'),
      overrides: [
        orderDetailProvider(
          'order-razorpay-pending',
        ).overrideWith((ref) async => order),
      ],
    );
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('order-pay-now-button')),
      200,
    );

    expect(find.byKey(const Key('order-pay-now-button')), findsOneWidget);
    expect(find.text('Pay now'), findsOneWidget);
    expect(find.text('Pay with UPI app'), findsNothing);
  });

  testWidgets('COD order does not show Pay now or UPI pay', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    final order = OrdersMockData.detailFor('order-groceries')!;
    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'order-groceries'),
      overrides: [
        orderDetailProvider(
          'order-groceries',
        ).overrideWith((ref) async => order),
      ],
    );
    await tester.pump();

    expect(find.byKey(const Key('order-pay-now-button')), findsNothing);
    expect(find.text('Pay with UPI app'), findsNothing);
  });

  testWidgets('order detail loading keeps back chrome not a spinner', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    final gate = Completer<OrderDetail?>();
    addTearDown(() {
      if (!gate.isCompleted) {
        gate.complete(null);
      }
    });

    await pumpCustomerMaterialApp(
      tester,
      home: const OrderDetailScreen(orderId: 'pending-order'),
      overrides: [
        orderDetailProvider.overrideWith((ref, orderId) => gate.future),
      ],
    );
    await tester.pump();

    expect(find.byKey(const Key('skeleton-list')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
