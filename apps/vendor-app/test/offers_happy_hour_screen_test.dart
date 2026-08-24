import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/store/presentation/offers_happy_hour_screen.dart';
import 'package:vendor_app/features/store/presentation/store_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders coupon form and late-night clearance', (tester) async {
    setPhoneSize(tester);

    await pumpVendorMaterialApp(
      tester,
      home: const OffersHappyHourScreen(),
    );

    expect(find.text('Offers & Happy Hour'), findsOneWidget);
    expect(find.text('CREATE A COUPON'), findsOneWidget);
    expect(find.text('DISCOUNT %'), findsOneWidget);
    expect(find.text('MIN. ORDER (₹)'), findsOneWidget);
    expect(find.text('Create Coupon'), findsOneWidget);
    expect(find.text('Late-Night Clearance'), findsOneWidget);
    expect(find.text('Auto 30% off after 10:00 PM'), findsOneWidget);
    expect(find.text('No coupons yet. Create one above.'), findsOneWidget);

    final discountField = tester.widget<TextField>(
      find.byKey(const Key('offers_discount_field')),
    );
    final minOrderField = tester.widget<TextField>(
      find.byKey(const Key('offers_min_order_field')),
    );
    expect(discountField.controller?.text, '15');
    expect(minOrderField.controller?.text, '200');

    final toggle = tester.widget<Switch>(
      find.byKey(const Key('offers_late_night_toggle')),
    );
    expect(toggle.value, isFalse);
  });

  testWidgets('create coupon callback fires with form values', (tester) async {
    setPhoneSize(tester);

    int? discount;
    int? minOrder;

    await pumpVendorMaterialApp(
      tester,
      home: OffersHappyHourScreen(
        onCreateCoupon: (d, m) {
          discount = d;
          minOrder = m;
        },
      ),
    );

    await tester.enterText(
      find.byKey(const Key('offers_discount_field')),
      '20',
    );
    await tester.enterText(
      find.byKey(const Key('offers_min_order_field')),
      '350',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('offers_create_coupon_button')));
    await tester.pumpAndSettle();

    expect(discount, 20);
    expect(minOrder, 350);
  });

  testWidgets('late-night toggle notifies callback', (tester) async {
    setPhoneSize(tester);

    bool? enabled;

    await pumpVendorMaterialApp(
      tester,
      home: OffersHappyHourScreen(
        onLateNightClearanceChanged: (value) => enabled = value,
      ),
    );

    await tester.tap(find.byKey(const Key('offers_late_night_toggle')));
    await tester.pumpAndSettle();

    expect(enabled, isTrue);
  });

  testWidgets('store menu opens Offers & Happy Hour screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.store,
      ),
    );

    expect(find.byType(StoreScreen), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);

    await tester.tap(find.byKey(const Key('store_menu_offers')));
    await tester.pumpAndSettle();

    expect(find.byType(OffersHappyHourScreen), findsOneWidget);
    expect(find.text('CREATE A COUPON'), findsOneWidget);
  });
}
