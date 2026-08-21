import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/growth/domain/growth_ads.dart';
import 'package:vendor_app/features/growth/presentation/growth_ads_screen.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders wallet, products, performance, and campaigns',
      (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: GrowthAdsScreen(),
      ),
    );

    expect(find.text('Growth & Ads'), findsOneWidget);
    expect(find.text('AD WALLET BALANCE'), findsOneWidget);
    expect(find.text('₹500'), findsOneWidget);
    expect(find.text('+ Top Up'), findsOneWidget);
    expect(find.text('LAUNCH NEW CAMPAIGN'), findsOneWidget);
    expect(find.text('HIGH INTENT'), findsOneWidget);
    expect(find.text('Top Search Ad'), findsOneWidget);
    expect(find.text('₹99/day'), findsOneWidget);
    expect(find.text('BRAND AWARENESS'), findsOneWidget);
    expect(find.text('Category Dominator'), findsOneWidget);
    expect(find.text('₹249/3 days'), findsOneWidget);
    expect(find.text('CAMPAIGN PERFORMANCE'), findsOneWidget);
    expect(find.text('2.4K'), findsOneWidget);
    expect(find.text('Impressions'), findsOneWidget);
    expect(find.text('186'), findsOneWidget);
    expect(find.text('Menu Opens'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('WhatsApp Leads'), findsOneWidget);
    expect(find.text('ACTIVE CAMPAIGNS'), findsOneWidget);
    expect(find.text('Search Boost – AC Repair'), findsOneWidget);
    expect(find.text('ACTIVE'), findsOneWidget);
    expect(find.text('1.2k Views · 14 Clicks'), findsOneWidget);
    expect(find.text('Day 4 of 7'), findsOneWidget);
    expect(find.text('₹45 / ₹99 spent'), findsOneWidget);
    expect(find.text('Category Banner - Groceries'), findsOneWidget);
    expect(find.text('COMPLETED'), findsOneWidget);
    expect(find.text('3.8k Views · 210 Clicks'), findsOneWidget);
  });

  testWidgets('top-up and product callbacks fire', (tester) async {
    setPhoneSize(tester);

    var topUpTapped = false;
    AdProductOffer? product;

    await tester.pumpWidget(
      MaterialApp(
        home: GrowthAdsScreen(
          onTopUp: () => topUpTapped = true,
          onProductTap: (offer) => product = offer,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('growth_ads_top_up')));
    await tester.pumpAndSettle();
    expect(topUpTapped, isTrue);

    await tester.tap(find.byKey(const Key('growth_ads_product_top-search')));
    await tester.pumpAndSettle();
    expect(product?.id, 'top-search');
  });

  testWidgets('back button pops the route', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GrowthAdsScreen(),
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Growth & Ads'), findsOneWidget);

    await tester.tap(find.byKey(const Key('growth_ads_back')));
    await tester.pumpAndSettle();
    expect(find.text('Growth & Ads'), findsNothing);
  });

  testWidgets('store Growth & Ads opens the growth screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.store,
      ),
    );

    await tester.tap(find.byKey(const Key('store_menu_growth_ads')));
    await tester.pumpAndSettle();

    expect(find.byType(GrowthAdsScreen), findsOneWidget);
    expect(find.text('AD WALLET BALANCE'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsNothing);
  });
}
