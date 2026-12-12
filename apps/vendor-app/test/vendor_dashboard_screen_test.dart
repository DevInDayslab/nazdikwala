import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_dashboard_screen.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders dashboard content and bottom nav', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    expect(find.text('Sharma General Store'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_owner_avatar')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('dashboard_owner_avatar')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
    expect(find.text('Open'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_status_open')), findsOneWidget);
    expect(find.text('2 Pending Requests'), findsOneWidget);
    expect(find.text("TODAY'S SALES"), findsOneWidget);
    expect(find.text('₹12,450'), findsOneWidget);
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('#1032'), findsOneWidget);
    expect(find.text('Merchant delivery'), findsWidgets);
    expect(find.text('2 items'), findsOneWidget);
    expect(find.text('#1032 · 2 items'), findsNothing);
    expect(find.text('PENDING'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Store'), findsOneWidget);
  });

  testWidgets('review orders links to orders tab', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    await tester.tap(find.byKey(const Key('review_orders_button')));
    await tester.pumpAndSettle();

    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('#1031 · Priya Nair'), findsOneWidget);
    expect(find.text('Orders'), findsWidgets);
  });

  testWidgets('add product opens add item screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    await tester.tap(find.byKey(const Key('quick_action_add_product')));
    await tester.pumpAndSettle();

    expect(find.text('Add Item'), findsOneWidget);
    expect(find.text('Save Item'), findsOneWidget);
    expect(find.text('BASIC DETAILS'), findsOneWidget);
  });

  testWidgets('bottom nav switches tabs', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    await tester.tap(find.text('Catalog'));
    await tester.pumpAndSettle();

    expect(find.text('Parle-G Biscuits'), findsOneWidget);
    expect(find.text('+ Add'), findsOneWidget);
    expect(find.text('Catalog'), findsWidgets);

    await tester.tap(find.text('Store'));
    await tester.pumpAndSettle();

    expect(find.text('Operating Hours & Timings'), findsOneWidget);
    expect(find.text('Shop ID: NZK-48213'), findsOneWidget);
    expect(find.text('Store'), findsWidgets);
  });

  testWidgets('timings quick action opens operating hours', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    await tester.tap(find.byKey(const Key('quick_action_timings')));
    await tester.pumpAndSettle();

    expect(find.text('Operating Hours'), findsOneWidget);
    expect(
      find.textContaining('automatically toggles Online / Offline'),
      findsOneWidget,
    );
  });

  testWidgets('home shop status selects open, busy, and closed', (
    tester,
  ) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(shopName: 'Sharma General Store'),
    );

    expect(find.byKey(const Key('dashboard_status_open')), findsOneWidget);
    expect(find.byKey(const Key('dashboard_status_busy')), findsOneWidget);
    expect(find.byKey(const Key('dashboard_status_closed')), findsOneWidget);

    await tester.tap(find.byKey(const Key('dashboard_status_busy')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dashboard_status_closed')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('dashboard_status_open')));
    await tester.pumpAndSettle();
  });

  testWidgets('self-pickup fulfilled order shows picked up not delivered', (
    tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VendorDashboardScreen(
            shopName: 'Saksham Store',
            recentOrders: const [
              VendorRecentOrder(
                customerName: 'Saksham Kochhar',
                orderNumber: 'NW-1789731064566-8803',
                itemCount: 1,
                status: VendorOrderStatus.delivered,
                statusChip: VendorOrderStatusChip(
                  label: 'PICKED UP',
                  style: VendorOrderStatusChipStyle.delivered,
                ),
                fulfillmentType: 'SELF_PICKUP',
              ),
              VendorRecentOrder(
                customerName: 'Rahul Sharma',
                orderNumber: 'NW-1789733650074-7198',
                itemCount: 1,
                status: VendorOrderStatus.delivered,
                statusChip: VendorOrderStatusChip(
                  label: 'DELIVERED',
                  style: VendorOrderStatusChipStyle.delivered,
                ),
                fulfillmentType: 'VENDOR_DELIVERY',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('PICKED UP'), findsOneWidget);
    expect(find.text('DELIVERED'), findsOneWidget);
    expect(find.text('Self-pickup'), findsOneWidget);
  });
}
