import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/catalog/application/catalog_provider.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/growth/application/growth_ads_provider.dart';
import 'package:vendor_app/features/growth/domain/growth_ads.dart';
import 'package:vendor_app/features/growth/presentation/ad_campaign_create_screen.dart';

class _EmptyCatalog extends CatalogNotifier {
  @override
  Future<List<CatalogItem>> build() async => const [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows ad wallet balance and blocks submit when bid exceeds it',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogProvider.overrideWith(_EmptyCatalog.new),
          adWalletProvider.overrideWith(
            (ref) async => const AdWallet(
              walletId: 'w1',
              balanceMinor: 200,
            ),
          ),
        ],
        child: const MaterialApp(home: AdCampaignCreateScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ad_wallet_create_balance')), findsOneWidget);
    expect(find.textContaining('Ad Wallet balance: ₹2'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Campaign name'), 'Promo');
    await tester.enterText(
      find.widgetWithText(TextField, 'CPC bid (₹ per click)'),
      '5',
    );
    await tester.tap(find.text('Submit campaign'));
    await tester.pump();

    expect(
      find.textContaining('Ad Wallet has ₹2. Top up at least ₹5'),
      findsOneWidget,
    );
  });
}
