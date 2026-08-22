import 'package:customer_app/features/orders/application/orders_provider.dart';
import 'package:customer_app/features/orders/presentation/order_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('order details show shop ID, bill and items', (tester) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: OrderDetailScreen(orderId: 'past-dhaba')),
      ),
    );
    await tester.pump();

    expect(find.text('Punjabi Dhaba'), findsWidgets);
    expect(find.text('Order Id: NZ48102'), findsOneWidget);
    expect(find.text('Nazdikwala ID: NW-PD-4412'), findsOneWidget);
    expect(find.text('Order Delivered'), findsOneWidget);
    expect(find.textContaining('Dal Makhani Thali'), findsOneWidget);
    expect(find.textContaining('Butter Naan'), findsOneWidget);
    expect(find.text('Shop delivery'), findsOneWidget);
    expect(find.textContaining('Paid via Razorpay'), findsOneWidget);
    expect(find.text('Reorder'), findsOneWidget);
    expect(find.textContaining('Free Delivery'), findsOneWidget);
  });

  testWidgets('pickup order shows Nazdikwala ID and self pickup', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: OrderDetailScreen(orderId: 'past-pharmacy')),
      ),
    );
    await tester.pump();

    expect(find.text('City Pharmacy'), findsWidgets);
    expect(find.text('Nazdikwala ID: NW-CP-0901'), findsOneWidget);
    expect(find.text('Self pickup'), findsOneWidget);
    expect(find.text('Order Picked Up'), findsOneWidget);
  });

  testWidgets('unknown order shows empty state', (tester) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: OrderDetailScreen(orderId: 'missing')),
      ),
    );
    await tester.pump();

    expect(find.text('Order not found'), findsOneWidget);
  });

  testWidgets('order rating stays on the detail page', (tester) async {
    await setPhoneSize(tester);
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        child: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return const MaterialApp(
              home: OrderDetailScreen(orderId: 'past-dhaba'),
            );
          },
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

    expect(find.text('Thanks for rating'), findsOneWidget);
    expect(find.text('Rate Your Order'), findsNothing);
    expect(find.byKey(const Key('order-rate-submit')), findsNothing);

    final review = container.read(ordersProvider).reviewFor('past-dhaba');
    expect(review?.rating, 5);
    expect(review?.comment, 'Great food');
  });
}
