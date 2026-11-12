import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/app_back.dart';
import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'helpers/session_prefs.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final prefs = await prefsWithCompletedSession();
    final router = createAppRouter(prefs: prefs);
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

  void expectNoDuplicateNavigatorKeys(WidgetTester tester) {
    Object? error = tester.takeException();
    while (error != null) {
      expect(
        error.toString(),
        isNot(contains('keyReservation.contains(key)')),
        reason: 'Navigator page keys must stay unique across pushes',
      );
      error = tester.takeException();
    }
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expectNoDuplicateNavigatorKeys(tester);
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

  test(
    'back pops when possible, otherwise goes home, and only home can exit',
    () {
      expect(
        decideAppBack(canPop: true, path: AppRoutes.search),
        AppBackDecision.goHome,
      );
      expect(
        decideAppBack(canPop: true, path: AppRoutes.home),
        AppBackDecision.pop,
      );
      expect(
        decideAppBack(canPop: false, path: AppRoutes.home),
        AppBackDecision.allowExit,
      );
      expect(
        decideAppBack(canPop: true, path: AppRoutes.shopsNearYou),
        AppBackDecision.pop,
      );
      expect(
        decideAppBack(canPop: true, path: '/shops/smart-bazaar'),
        AppBackDecision.pop,
      );
      expect(
        decideAppBack(canPop: false, path: AppRoutes.search),
        AppBackDecision.goHome,
      );
      expect(
        decideAppBack(canPop: false, path: AppRoutes.cart),
        AppBackDecision.goHome,
      );
      expect(
        decideAppBack(canPop: false, path: '/shops/smart-bazaar'),
        AppBackDecision.goHome,
      );
      expect(
        decideAppBack(canPop: false, path: AppRoutes.welcome),
        AppBackDecision.goHome,
      );
    },
  );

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

  testWidgets('go search from shops near you shows explore feed', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = await pumpApp(tester);

    router.go(AppRoutes.shopsNearYou);
    await settle(tester);
    expect(find.text('Shops Near You'), findsOneWidget);

    router.go(AppRoutes.search);
    await settle(tester);
    await tester.pump();
    expect(router.state.uri.path, AppRoutes.search);
    expect(find.byKey(const Key('explore-grid')), findsOneWidget);
  });

  testWidgets('system back from a tab without history goes home', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = await pumpApp(tester);

    router.go(AppRoutes.home);
    await settle(tester);
    expectNoDuplicateNavigatorKeys(tester);
    router.go(AppRoutes.search);
    await settle(tester);
    expectNoDuplicateNavigatorKeys(tester);
    expect(router.state.uri.path, AppRoutes.search);

    await tester.binding.handlePopRoute();
    await settle(tester);
    expectNoDuplicateNavigatorKeys(tester);
    expect(router.state.uri.path, AppRoutes.home);
  });

  testWidgets(
    'system back from a pushed screen returns to the previous screen',
    (tester) async {
      await setPhoneSize(tester);
      final router = await pumpApp(tester);

      router.go(AppRoutes.home);
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      router.push(AppRoutes.shopDetailPath('smart-bazaar'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(router.state.uri.path, AppRoutes.shopDetailPath('smart-bazaar'));

      await tester.binding.handlePopRoute();
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(router.state.uri.path, AppRoutes.home);
    },
  );

  testWidgets(
    'system back from a stack of overlays pops one screen at a time',
    (tester) async {
      await setPhoneSize(tester);
      final router = await pumpApp(tester);

      router.go(AppRoutes.home);
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      router.push(AppRoutes.shopDetailPath('smart-bazaar'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      router.push(AppRoutes.productDetailPath('running-shoes'));
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(
        router.state.uri.path,
        AppRoutes.productDetailPath('running-shoes'),
      );

      await tester.binding.handlePopRoute();
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(router.state.uri.path, AppRoutes.shopDetailPath('smart-bazaar'));

      await tester.binding.handlePopRoute();
      await settle(tester);
      expectNoDuplicateNavigatorKeys(tester);
      expect(router.state.uri.path, AppRoutes.home);
    },
  );

  testWidgets(
    'back from jobs or events opened from categories returns to categories',
    (tester) async {
      await setPhoneSize(tester);
      final router = await pumpApp(tester);

      router.go(AppRoutes.categories);
      await settle(tester);
      expect(router.state.uri.path, AppRoutes.categories);

      final delivery = find.text('Delivery');
      await tester.dragUntilVisible(
        delivery,
        find.byKey(const Key('categories-scroll')),
        const Offset(0, -280),
      );
      await tester.ensureVisible(delivery);
      await tester.pumpAndSettle();
      await tester.tap(delivery);
      await settle(tester);
      expect(router.state.uri.path, AppRoutes.jobsNearYou);
      expect(find.text('Jobs Near You'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(router.state.uri.path, AppRoutes.categories);
      expect(find.text('Shop nearby'), findsOneWidget);

      final eventsTile = find.text('Events').last;
      await tester.dragUntilVisible(
        find.text('Fun & stay'),
        find.byKey(const Key('categories-scroll')),
        const Offset(0, -280),
      );
      await tester.ensureVisible(eventsTile);
      await tester.pumpAndSettle();
      await tester.tap(eventsTile);
      await settle(tester);
      expect(router.state.uri.path, AppRoutes.localEvents);

      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(router.state.uri.path, AppRoutes.categories);
    },
  );

  testWidgets('system back from an overlay without history goes home', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final router = await pumpApp(tester);

    router.go(AppRoutes.shopDetailPath('smart-bazaar'));
    await settle(tester);
    expectNoDuplicateNavigatorKeys(tester);
    expect(router.state.uri.path, AppRoutes.shopDetailPath('smart-bazaar'));

    await tester.binding.handlePopRoute();
    await settle(tester);
    expectNoDuplicateNavigatorKeys(tester);
    expect(router.state.uri.path, AppRoutes.home);
  });
}
