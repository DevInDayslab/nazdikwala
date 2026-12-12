import 'package:customer_app/features/messages/application/messages_provider.dart';
import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/categories/presentation/categories_screen.dart';
import 'package:customer_app/features/discovery/application/discovery_provider.dart';
import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:customer_app/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:customer_app/features/shell/application/customer_main_tab_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_prefs.dart';
import 'support/customer_test_harness.dart';

class _CategoriesTabActiveNotifier extends CustomerMainTabIndexNotifier {
  @override
  HomeNavItem build() => HomeNavItem.categories;
}

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('categories screen lists nearby browse sections', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = false;
    addTearDown(() => AppConfig.useApiOverride = null);

    await pumpCustomerMaterialApp(
      tester,
      home: const CategoriesScreen(),
      overrides: [
        messagesUnreadBadgeProvider.overrideWith((ref) => 0),
        customerMainTabIndexProvider.overrideWith(
          _CategoriesTabActiveNotifier.new,
        ),
      ],
    );
    await tester.pump();

    expect(find.text('Search shops, food, jobs...'), findsOneWidget);
    expect(find.text('Shop'), findsWidgets);
    expect(find.text('Services'), findsWidgets);
    expect(find.text('Food'), findsWidgets);
    expect(find.text('Shop nearby'), findsOneWidget);
    expect(find.text('Grocery'), findsOneWidget);
    expect(find.text('Electronics'), findsWidgets);
    expect(find.text('Tailoring'), findsWidgets);
    expect(find.text('Home services'), findsOneWidget);
    expect(find.text('Plumbers'), findsOneWidget);
    expect(find.text('Electricians'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Stores in spotlight'),
      find.byKey(const Key('categories-scroll')),
      const Offset(0, -350),
    );
    expect(find.text('Stores in spotlight'), findsOneWidget);
  });

  testWidgets('shows browse skeleton while API categories load', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    final completer = Completer<List<DiscoveryCategory>>();
    addTearDown(() {
      if (!completer.isCompleted) {
        completer.complete(const []);
      }
    });

    await pumpCustomerMaterialApp(
      tester,
      home: const CategoriesScreen(),
      overrides: [
        messagesUnreadBadgeProvider.overrideWith((ref) => 0),
        customerMainTabIndexProvider.overrideWith(
          _CategoriesTabActiveNotifier.new,
        ),
        discoveryCategoriesProvider('SHOP').overrideWith((ref) async {
          return completer.future;
        }),
        discoveryCategoriesProvider(
          'SERVICE_PROVIDER',
        ).overrideWith((ref) async => const <DiscoveryCategory>[]),
        discoveryResultProvider(
          shopsDiscoveryParams,
        ).overrideWith((ref) async => const DiscoveryResult()),
      ],
    );
    await tester.pump();

    expect(find.byKey(const Key('categories-browse-skeleton')), findsOneWidget);
    expect(find.text('Shop nearby'), findsNothing);

    completer.complete(const []);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('categories-browse-skeleton')), findsNothing);
  });

  testWidgets('hides empty lifestyle and spotlight sections', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    await pumpCustomerMaterialApp(
      tester,
      home: const CategoriesScreen(),
      overrides: [
        messagesUnreadBadgeProvider.overrideWith((ref) => 0),
        customerMainTabIndexProvider.overrideWith(
          _CategoriesTabActiveNotifier.new,
        ),
        discoveryCategoriesProvider('SHOP').overrideWith(
          (ref) async => const [
            DiscoveryCategory(
              id: 'grocery',
              name: 'Grocery',
              slug: 'grocery-kirana',
              vendorKind: 'SHOP',
            ),
          ],
        ),
        discoveryCategoriesProvider(
          'SERVICE_PROVIDER',
        ).overrideWith((ref) async => const <DiscoveryCategory>[]),
        discoveryResultProvider(shopsDiscoveryParams).overrideWith(
          (ref) async => const DiscoveryResult(
            vendors: [DiscoveryVendor(id: 'v1', name: 'Corner Store')],
          ),
        ),
      ],
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Picks for your lifestyle'), findsNothing);
    expect(find.text('Lifestyle'), findsNothing);
    expect(find.text('Home services'), findsNothing);
    expect(find.text('Stores in spotlight'), findsOneWidget);
    expect(find.text('Shop nearby'), findsOneWidget);
  });

  testWidgets('shows fun and stay browse section when API mode is on', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    await pumpCustomerMaterialApp(
      tester,
      home: const CategoriesScreen(),
      overrides: [
        messagesUnreadBadgeProvider.overrideWith((ref) => 0),
        customerMainTabIndexProvider.overrideWith(
          _CategoriesTabActiveNotifier.new,
        ),
        discoveryCategoriesProvider('SHOP').overrideWith(
          (ref) async => const [
            DiscoveryCategory(
              id: 'grocery',
              name: 'Grocery',
              slug: 'grocery-kirana',
              vendorKind: 'SHOP',
            ),
          ],
        ),
        discoveryCategoriesProvider(
          'SERVICE_PROVIDER',
        ).overrideWith((ref) async => const <DiscoveryCategory>[]),
        discoveryResultProvider(
          shopsDiscoveryParams,
        ).overrideWith((ref) async => const DiscoveryResult()),
      ],
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Fun & stay'), findsOneWidget);
    expect(find.text('Events'), findsWidgets);
  });

  testWidgets('categories tab via shell does not throw', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = false;
    addTearDown(() => AppConfig.useApiOverride = null);
    final prefs = await prefsWithCompletedSession();
    final router = createAppRouter(prefs: prefs);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    router.go(AppRoutes.categories);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Categories'), findsOneWidget);
    expect(find.text('Shop nearby'), findsOneWidget);
    expect(find.text('Grocery'), findsOneWidget);
    expect(find.text('Tailoring'), findsWidgets);
  });
}
