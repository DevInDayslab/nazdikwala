import 'package:customer_app/features/orders/presentation/orders_screen.dart';
import 'package:customer_app/features/orders/presentation/widgets/orders_shared_widgets.dart';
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

  testWidgets('orders screen shows Nazdikwala categories and store cards', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OrdersScreen())),
    );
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
        home: Scaffold(
          body: OrdersHeader(onBack: () {}),
        ),
      ),
    );
    await tester.pump();

    final backLeft = tester.getTopLeft(find.byTooltip('Back')).dx;
    expect(backLeft, closeTo(4, 1));
  });

  testWidgets('bookings tab shows service shops only', (tester) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: OrdersScreen())),
    );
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
}
