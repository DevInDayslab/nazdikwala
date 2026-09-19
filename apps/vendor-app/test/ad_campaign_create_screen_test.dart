import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/catalog/application/catalog_provider.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/growth/application/growth_ads_provider.dart';
import 'package:vendor_app/features/growth/domain/growth_ads.dart';
import 'package:vendor_app/features/growth/presentation/ad_campaign_create_screen.dart';
import 'package:vendor_app/features/vendor/application/vendor_profile_provider.dart';
import 'package:vendor_app/features/vendor/domain/vendor_profile.dart';

class _EmptyCatalog extends CatalogNotifier {
  @override
  Future<List<CatalogItem>> build() async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Widget wrap({
    AdWallet wallet = const AdWallet(walletId: 'w1', balanceMinor: 200),
    VendorProfile? profile,
    AdPromotionType initialType = AdPromotionType.vendor,
  }) {
    return ProviderScope(
      overrides: [
        catalogProvider.overrideWith(_EmptyCatalog.new),
        adWalletProvider.overrideWith((ref) async => wallet),
        myVendorProvider.overrideWith(
          (ref) async => profile ?? VendorProfile.preview(),
        ),
        adCategoriesProvider.overrideWith(
          (ref) async => const [
            AdCategoryOption(id: 'cat-1', name: 'Kirana'),
          ],
        ),
        vendorJobsListProvider.overrideWith(
          (ref) async => const [
            {'id': 'job-1', 'title': 'Store helper', 'status': 'ACTIVE'},
          ],
        ),
      ],
      child: MaterialApp(
        home: AdCampaignCreateScreen(initialType: initialType),
      ),
    );
  }

  testWidgets('shows ad wallet balance and blocks submit when bid exceeds it',
      (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ad_wallet_create_balance')), findsOneWidget);
    expect(find.textContaining('Ad Wallet balance: ₹2'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Campaign name'), 'Promo');
    await tester.enterText(
      find.widgetWithText(TextField, 'CPC bid (₹ per click)'),
      '5',
    );
    await tester.ensureVisible(find.text('Submit campaign'));
    await tester.tap(find.text('Submit campaign'));
    await tester.pump();

    expect(
      find.textContaining('Ad Wallet has ₹2. Top up at least ₹5'),
      findsOneWidget,
    );
  });

  testWidgets('asks for shop banner or a custom poster', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      wrap(wallet: const AdWallet(walletId: 'w1', balanceMinor: 50000)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ad banner'), findsOneWidget);
    expect(find.text('Shop banner'), findsOneWidget);
    expect(find.text('Upload poster'), findsOneWidget);
    expect(find.byKey(const Key('ad_banner_preview')), findsOneWidget);
    expect(find.text('No shop banner yet'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign name'),
      'Saksham Promo',
    );
    await tester.ensureVisible(find.text('Submit campaign'));
    await tester.tap(find.text('Submit campaign'));
    await tester.pump();

    expect(
      find.textContaining('This shop has no banner yet'),
      findsOneWidget,
    );
  });

  testWidgets('category boost asks for a category before submit', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      wrap(
        wallet: const AdWallet(walletId: 'w1', balanceMinor: 50000),
        initialType: AdPromotionType.category,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select category'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign name'),
      'Kirana boost',
    );
    await tester.ensureVisible(find.text('Submit campaign'));
    await tester.tap(find.text('Submit campaign'));
    await tester.pump();

    expect(find.text('Select a category to boost'), findsOneWidget);
  });

  testWidgets('job boost asks for a job before submit', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      wrap(
        wallet: const AdWallet(walletId: 'w1', balanceMinor: 50000),
        initialType: AdPromotionType.job,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select job'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign name'),
      'Job boost',
    );
    await tester.ensureVisible(find.text('Submit campaign'));
    await tester.tap(find.text('Submit campaign'));
    await tester.pump();

    expect(find.text('Select a job to boost'), findsOneWidget);
  });
}
