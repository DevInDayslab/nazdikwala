import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/features/shops/presentation/shop_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  Future<void> pumpShopDetail(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopDetailScreen(shopId: 'shiv-electronics'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opening report sheet does not crash', (tester) async {
    await pumpShopDetail(tester);

    await tester.scrollUntilVisible(
      find.text('Report issue'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Report issue'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Report '), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('submitting report closes sheet without crash', (tester) async {
    await pumpShopDetail(tester);

    await tester.scrollUntilVisible(
      find.text('Report issue'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Report issue'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fraud'));
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
