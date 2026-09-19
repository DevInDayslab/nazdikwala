import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/orders/presentation/new_order_request_screen.dart';
import 'package:vendor_app/features/orders/presentation/order_details_screen.dart';
import 'package:vendor_app/features/orders/presentation/orders_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders pending orders list content', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: OrdersScreen(initialTab: OrdersTab.pending)),
    );

    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('#1032 · Rahul Sharma'), findsOneWidget);
    expect(find.text('Merchant delivery · 1.2 km'), findsOneWidget);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.text('2x Paneer Butter Masala'), findsOneWidget);
    expect(find.text('4x Tandoori Roti'), findsOneWidget);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    expect(find.text('Accept Order'), findsOneWidget);
    expect(find.textContaining('Expires in'), findsOneWidget);
    expect(
      find.byKey(const Key('pending_order_accept_button')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('pending_order_timer')), findsOneWidget);
    expect(find.text('PREPARING'), findsNothing);
    expect(find.text('OUT FOR DELIVERY'), findsNothing);
  });

  testWidgets('opens on the active orders tab', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(const MaterialApp(home: OrdersScreen()));

    expect(find.text('#1031 · Priya Nair'), findsOneWidget);
    expect(find.text('Merchant delivery · 0.8 km'), findsOneWidget);
    expect(find.text('2x Paneer Butter Masala'), findsOneWidget);
    expect(find.text('PREPARING'), findsOneWidget);
    expect(find.text('#1029 · Aman Verma'), findsOneWidget);
    expect(find.text('Merchant delivery · 1.5 km'), findsOneWidget);
    expect(find.text('1x Cold Coffee'), findsOneWidget);
    expect(find.text('OUT FOR DELIVERY'), findsOneWidget);
    expect(find.text('PENDING'), findsNothing);
    expect(find.text('Accept Order'), findsNothing);
    expect(find.byKey(const Key('pending_order_timer')), findsNothing);
  });

  testWidgets('swiping orders page moves to next and previous tabs', (
    tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(home: OrdersScreen(initialTab: OrdersTab.pending)),
    );

    expect(find.text('#1032 · Rahul Sharma'), findsOneWidget);

    await tester.fling(
      find.byKey(const Key('orders_page_view')),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('#1031 · Priya Nair'), findsOneWidget);
    expect(find.text('PREPARING'), findsOneWidget);
    expect(find.text('PENDING'), findsNothing);

    await tester.fling(
      find.byKey(const Key('orders_page_view')),
      const Offset(-400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('#1028 · Neha Gupta'), findsOneWidget);
    expect(find.text('DELIVERED'), findsOneWidget);
    expect(find.text('PICKED UP'), findsOneWidget);
    expect(find.text('PREPARING'), findsNothing);

    await tester.fling(
      find.byKey(const Key('orders_page_view')),
      const Offset(400, 0),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('#1031 · Priya Nair'), findsOneWidget);
    expect(find.text('PREPARING'), findsOneWidget);
  });

  testWidgets('switches to completed orders tab', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(const MaterialApp(home: OrdersScreen()));

    await tester.tap(find.text('Completed'));
    await tester.pumpAndSettle();

    expect(find.text('#1028 · Neha Gupta'), findsOneWidget);
    expect(find.text('Merchant delivery · 0.6 km'), findsOneWidget);
    expect(find.text('Self-pickup'), findsOneWidget);
    expect(find.text('₹510'), findsOneWidget);
    expect(find.text('1x Veg Thali'), findsNothing);
    expect(find.text('1x Chicken Biryani'), findsNothing);
    expect(find.text('3 items'), findsNothing);
    expect(find.text('2 items'), findsNothing);
    expect(find.text('DELIVERED'), findsOneWidget);
    expect(find.text('PICKED UP'), findsOneWidget);
    expect(find.text('PENDING'), findsNothing);
  });

  testWidgets('completed pickup order shows picked up not delivered', (
    tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: OrdersScreen(
          completedOrders: const [
            VendorOrder(
              orderNumber: '#NW-1789731064566-8803',
              customerName: 'Saksham Kochhar',
              itemCount: 1,
              totalLabel: '₹125',
              status: VendorListOrderStatus.delivered,
              deliveryType: VendorOrderDeliveryType.pickup,
              fulfillmentType: 'SELF_PICKUP',
            ),
          ],
          initialTab: OrdersTab.completed,
        ),
      ),
    );

    expect(find.text('PICKED UP'), findsOneWidget);
    expect(find.text('DELIVERED'), findsNothing);
    expect(find.text('Self-pickup'), findsOneWidget);
  });

  testWidgets('completed tab shows not accepted for expired order', (
    tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: OrdersScreen(
          completedOrders: const [
            VendorOrder(
              orderNumber: '#NW-1789669292121-4773',
              customerName: 'Saksham Kochhar',
              itemCount: 3,
              totalLabel: '₹293',
              status: VendorListOrderStatus.notAccepted,
              deliveryType: VendorOrderDeliveryType.pickup,
              itemSummaries: ['9x Amul Milk 500ml'],
            ),
          ],
          initialTab: OrdersTab.completed,
        ),
      ),
    );

    expect(find.text('NOT ACCEPTED'), findsOneWidget);
    expect(find.text('PREPARING'), findsNothing);
    expect(
      find.text('#NW-1789669292121-4773 · Saksham Kochhar'),
      findsOneWidget,
    );
  });

  testWidgets('shell orders tab shows orders screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    expect(find.byType(OrdersScreen), findsOneWidget);
    expect(find.text('#1031 · Priya Nair'), findsOneWidget);
    expect(find.text('PREPARING'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);
  });

  testWidgets('pending accept button opens new order request', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    await tester.tap(find.text('Pending'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pending_order_accept_button')));
    await tester.pumpAndSettle();

    expect(find.byType(NewOrderRequestScreen), findsOneWidget);
    expect(find.text('DELIVERY CHARGE'), findsOneWidget);
    expect(find.textContaining('from your shop'), findsOneWidget);
  });

  testWidgets('pending order opens new order request', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    await tester.tap(find.text('Pending'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('#1032 · Rahul Sharma'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(NewOrderRequestScreen), findsOneWidget);
    expect(find.byKey(const Key('accept_order_button')), findsOneWidget);
  });

  testWidgets('accept order opens order details after customer payment claim', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    await tester.tap(find.text('#1031 · Priya Nair'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderDetailsScreen), findsOneWidget);
    expect(find.text('Ready for Dispatch'), findsOneWidget);
  });

  testWidgets('preparing order opens order details', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.orders,
      ),
    );

    await tester.tap(find.text('#1031 · Priya Nair'));
    await tester.pumpAndSettle();

    expect(find.byType(OrderDetailsScreen), findsOneWidget);
    expect(find.text('Order #1031'), findsOneWidget);
  });
}
