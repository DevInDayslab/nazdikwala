import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/growth/application/growth_ads_provider.dart';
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

  Widget wrap(Widget child) {
    return ProviderScope(
      overrides: [
        growthAdsProvider.overrideWith(
          (ref) async => GrowthAdsPreviewData.snapshot,
        ),
        adWalletProvider.overrideWith(
          (ref) async => GrowthAdsPreviewData.wallet,
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('renders campaign launch cards, performance, and campaigns',
      (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(wrap(const GrowthAdsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Growth & Ads'), findsOneWidget);
    expect(find.byKey(const Key('ad_wallet_card')), findsOneWidget);
    expect(find.text('AD WALLET'), findsOneWidget);
    expect(find.text('₹250'), findsOneWidget);
    expect(find.text('LAUNCH NEW CAMPAIGN'), findsOneWidget);
    expect(find.text('Promote Shop'), findsOneWidget);
    expect(find.text('Promote Product'), findsOneWidget);
    expect(find.text('Category Boost'), findsOneWidget);
    expect(find.text('Job Boost'), findsOneWidget);
    expect(find.text('CAMPAIGN PERFORMANCE'), findsOneWidget);
    expect(find.text('Impressions'), findsOneWidget);
    expect(find.text('YOUR CAMPAIGNS'), findsOneWidget);
    expect(find.text('Search Boost – AC Repair'), findsOneWidget);
    expect(find.text('Category Banner - Groceries'), findsOneWidget);
  });

  testWidgets('back button pops the route', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      wrap(
        Builder(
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
      home: ProviderScope(
        overrides: [
          growthAdsProvider.overrideWith(
            (ref) async => GrowthAdsPreviewData.snapshot,
          ),
          adWalletProvider.overrideWith(
            (ref) async => GrowthAdsPreviewData.wallet,
          ),
        ],
        child: VendorShellScreen(
          shopName: 'Sharma General Store',
          initialTab: VendorNavItem.store,
        ),
      ),
    );

    final growthTile = find.byKey(const Key('store_menu_growth_ads'));
    await tester.scrollUntilVisible(growthTile, 300);
    await tester.tap(growthTile);
    await tester.pumpAndSettle();

    expect(find.byType(GrowthAdsScreen), findsOneWidget);
    expect(find.text('Promote Shop'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsNothing);
  });
}
