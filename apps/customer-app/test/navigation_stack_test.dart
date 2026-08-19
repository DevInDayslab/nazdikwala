import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final router = createAppRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await tester.pump();
    return router;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  void expectNoDuplicateNavigatorKeys(WidgetTester tester) {
    final error = tester.takeException();
    if (error == null) {
      return;
    }
    expect(
      error.toString(),
      isNot(contains('keyReservation.contains(key)')),
      reason: 'Navigator page keys must stay unique across pushes',
    );
  }

  test('legacy product and shop URLs redirect onto overlay routes', () {
    expect(
      redirectLegacyDetailPaths('/home/products/running-shoes'),
      '/products/running-shoes',
    );
    expect(
      redirectLegacyDetailPaths('/home/shops/smart-bazaar/catalogue'),
      '/shop-catalogue/smart-bazaar',
    );
    expect(
      redirectLegacyDetailPaths('/home/shops/smart-bazaar'),
      '/shops/smart-bazaar',
    );
    expect(redirectLegacyDetailPaths('/home/shops'), isNull);
    expect(redirectLegacyDetailPaths('/products/running-shoes'), isNull);
  });

  testWidgets(
    'product and shop pushes from home, explore, and PDP stay stable',
    (tester) async {
      await setPhoneSize(tester);
      final router = await pumpApp(tester);

      router.go(AppRoutes.home);
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);

      router.push(AppRoutes.productDetailPath('running-shoes'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('Running Shoes'), findsWidgets);

      router.push(AppRoutes.productDetailPath('iphone-15'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('iPhone 15 128GB'), findsWidgets);

      router.push(AppRoutes.shopCataloguePath('fresh-mart'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('Fresh Mart'), findsWidgets);

      router.go(AppRoutes.search);
      await settle(tester);
      router.push(AppRoutes.productDetailPath('running-shoes'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('Running Shoes'), findsWidgets);

      router.push(AppRoutes.shopDetailPath('smart-bazaar'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('Smart Bazaar'), findsWidgets);

      router.push(AppRoutes.profileWishlist);
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      router.push(AppRoutes.productDetailPath('iphone-15'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(find.text('iPhone 15 128GB'), findsWidgets);
    },
  );
}
