import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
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

  testWidgets('renders store header, sections, and menu items', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StoreScreen(shopName: 'Sharma General Store')),
      ),
    );

    expect(find.text('Store'), findsOneWidget);
    expect(find.text('Sharma General Store'), findsOneWidget);
    expect(find.text('Shop ID: NZK-48213'), findsOneWidget);
    expect(find.byKey(const Key('store_banner_image')), findsOneWidget);
    expect(find.byKey(const Key('store_owner_photo')), findsOneWidget);
    expect(find.text('VERIFIED VENDOR'), findsOneWidget);
    expect(find.text('BUSINESS OPERATIONS'), findsOneWidget);
    expect(find.text('MARKETING'), findsOneWidget);
    expect(find.text('ACCOUNT'), findsOneWidget);
    expect(find.text('Operating Hours & Timings'), findsOneWidget);
    expect(find.text('Payment & Fulfillment'), findsOneWidget);
    expect(find.text('Riders'), findsOneWidget);
    expect(find.text('Growth & Ads'), findsOneWidget);
    expect(find.text('Offers & Happy Hour'), findsOneWidget);
    expect(find.text('Preferences'), findsOneWidget);
    expect(find.text('Store Profile & QR'), findsOneWidget);
    expect(find.text('Logout'), findsOneWidget);
  });

  testWidgets('menu item tap callback fires', (tester) async {
    setPhoneSize(tester);

    StoreMenuItem? tapped;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreScreen(onMenuItemTap: (item) => tapped = item),
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('store_menu_growth_ads')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('store_menu_growth_ads')));
    await tester.pumpAndSettle();

    expect(tapped, StoreMenuItem.growthAds);
  });

  testWidgets('logout menu item tap callback fires', (tester) async {
    setPhoneSize(tester);

    StoreMenuItem? tapped;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreScreen(onMenuItemTap: (item) => tapped = item),
        ),
      ),
    );

    await tester.ensureVisible(find.byKey(const Key('store_menu_logout')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('store_menu_logout')));
    await tester.pumpAndSettle();

    expect(tapped, StoreMenuItem.logout);
  });

  testWidgets('edit profile callback fires', (tester) async {
    setPhoneSize(tester);

    var profileTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreScreen(
            shopName: 'Saksham Store',
            onEditProfile: () => profileTaps++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('store_edit_profile')));
    await tester.pump();

    expect(profileTaps, 1);
    expect(find.text('Edit profile'), findsOneWidget);
  });

  testWidgets('edit banner and photo callbacks fire', (tester) async {
    setPhoneSize(tester);

    var bannerTaps = 0;
    var photoTaps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StoreScreen(
            shopName: 'Saksham Store',
            onEditBanner: () => bannerTaps++,
            onEditOwnerPhoto: () => photoTaps++,
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('store_edit_banner')));
    await tester.tap(find.byKey(const Key('store_edit_photo')));
    await tester.pump();

    expect(bannerTaps, 1);
    expect(photoTaps, 1);
    expect(find.text('Change banner'), findsOneWidget);
  });

  testWidgets('store tab opens Store screen in shell', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.store,
      ),
    );

    expect(find.text('Operating Hours & Timings'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsOneWidget);
    expect(find.byType(StoreScreen), findsOneWidget);
  });
}
