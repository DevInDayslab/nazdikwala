import 'package:flutter/material.dart';
import 'package:vendor_app/core/constants/app_constants.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/store/domain/shop_qr.dart';
import 'package:vendor_app/features/store/presentation/shop_qr_screen.dart';

import 'support/vendor_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('renders mock shop QR poster and actions', (tester) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: ShopQrScreen(shopQr: ShopQrPreviewData.mock),
      ),
    );

    expect(find.text('Shop QR'), findsOneWidget);
    expect(
      find.image(AssetImage(AppConstants.logoAsset)),
      findsOneWidget,
    );
    expect(find.text('Sharma General Store'), findsOneWidget);
    expect(find.text('SHOP ID'), findsOneWidget);
    expect(find.text('NZK-48213'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.byKey(const Key('shop_qr_image')), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('download and share callbacks fire', (tester) async {
    setPhoneSize(tester);

    var downloaded = false;
    var shared = false;

    await tester.pumpWidget(
      MaterialApp(
        home: ShopQrScreen(
          shopQr: ShopQrPreviewData.mock,
          onDownloadPdf: () => downloaded = true,
          onShare: () => shared = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('shop_qr_download_pdf')));
    await tester.pump();
    expect(downloaded, isTrue);

    await tester.tap(find.byKey(const Key('shop_qr_share')));
    await tester.pump();
    expect(shared, isTrue);
  });

  testWidgets('back callback fires', (tester) async {
    setPhoneSize(tester);

    var wentBack = false;

    await tester.pumpWidget(
      MaterialApp(
        home: ShopQrScreen(
          shopQr: ShopQrPreviewData.mock,
          onBack: () => wentBack = true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('shop_qr_back')));
    await tester.pump();
    expect(wentBack, isTrue);
  });

  testWidgets('store profile QR menu opens Shop QR screen', (tester) async {
    setPhoneSize(tester);

    await pumpVendorShell(
      tester,
      home: VendorShellScreen(
        shopName: 'Sharma General Store',
        initialTab: VendorNavItem.store,
      ),
    );

    expect(find.text('Store Profile & QR'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('store_menu_profile_qr')),
      100,
    );
    await tester.tap(find.byKey(const Key('store_menu_profile_qr')));
    await tester.pumpAndSettle();

    expect(find.byType(ShopQrScreen), findsOneWidget);
    expect(find.text('Shop QR'), findsOneWidget);
    expect(find.text('NZK-48213'), findsOneWidget);
    expect(find.byType(VendorBottomNav), findsNothing);
  });

  test('preview payload matches customer shop URL shape', () {
    expect(
      ShopQr.payloadForShopId('NZK-48213'),
      'https://gloxal.app/home/shops/NZK-48213',
    );
    expect(ShopQrPreviewData.mock.shopId, 'NZK-48213');
    expect(ShopQrPreviewData.mock.shopName, 'Sharma General Store');
  });
}
