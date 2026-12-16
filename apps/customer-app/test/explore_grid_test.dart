import 'package:customer_app/features/messages/application/messages_provider.dart';
import 'package:customer_app/features/products/presentation/widgets/product_tile.dart';
import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/discovery/application/discovery_provider.dart';
import 'package:customer_app/features/discovery/data/discovery_models.dart';
import 'package:customer_app/features/search/data/search_local_store.dart';
import 'package:customer_app/features/search/data/search_mock_data.dart';
import 'package:customer_app/features/search/data/search_models.dart';
import 'package:customer_app/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:customer_app/features/search/presentation/search_screen.dart';
import 'package:customer_app/features/shell/application/customer_main_tab_provider.dart';
import 'package:customer_app/features/stories/data/stories.dart';
import 'package:customer_app/features/search/presentation/widgets/explore_grid.dart';
import 'package:customer_app/features/search/presentation/widgets/explore_feed_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SearchTabActiveNotifier extends CustomerMainTabIndexNotifier {
  @override
  HomeNavItem build() => HomeNavItem.search;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = false;
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> pumpSearchScreen(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      searchRecentStorageKey: SearchMockData.recentSearches,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storiesProvider.overrideWith((ref, following) async => const []),
          messagesUnreadBadgeProvider.overrideWith((ref) => 0),
          sharedPreferencesProvider.overrideWithValue(prefs),
          customerMainTabIndexProvider.overrideWith(
            _SearchTabActiveNotifier.new,
          ),
        ],
        child: const MaterialApp(home: Scaffold(body: SearchScreen())),
      ),
    );
    await tester.pump();
  }

  test('explore tiles expose feed header, offer, and CTA copy', () {
    final tiles = SearchMockData.exploreTiles;
    final sponsored = tiles.where((tile) => tile.isSponsored).toList();
    final shops = tiles.where((tile) => tile.kind == ExploreTileKind.shop);
    final products = tiles.where(
      (tile) => tile.kind == ExploreTileKind.product,
    );

    expect(tiles, isNotEmpty);
    expect(sponsored, isNotEmpty);
    expect(sponsored.first.headerMeta, contains('Ad'));
    expect(shops, isNotEmpty);
    expect(shops.first.ctaText, 'Shop Now');
    expect(products, isNotEmpty);
    expect(products.first.ctaText, 'View product');
  });

  testWidgets('idle explore feed shows chips, ad labels, and CTA copy', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpSearchScreen(tester);

    expect(find.byKey(const Key('explore-grid')), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Shops'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.textContaining('Ad'), findsWidgets);
    expect(find.text('Shop Now'), findsNothing);
    expect(find.text('Search shops, products, services'), findsOneWidget);
    expect(find.text('Search Jobs'), findsNothing);
    expect(find.byType(ProductTile), findsWidgets);
    expect(find.text('Recent'), findsNothing);
  });

  testWidgets('focusing the search field shows recents and trending', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpSearchScreen(tester);

    await tester.tap(find.byType(TextField));
    await tester.pump();

    expect(find.byKey(const Key('explore-grid')), findsNothing);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Shiv Electronics'), findsWidgets);
    expect(find.text('Trending'), findsOneWidget);
  });

  testWidgets('submitting a query shows search results', (tester) async {
    await setPhoneSize(tester);
    await pumpSearchScreen(tester);

    await tester.enterText(find.byType(TextField), 'iphone');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    expect(find.byKey(const Key('explore-grid')), findsNothing);
    expect(find.textContaining('results for "iphone"'), findsOneWidget);
    expect(find.text('iPhone 15 128GB'), findsOneWidget);
  });

  testWidgets('tapping an explore tile reports the selected item', (
    tester,
  ) async {
    await setPhoneSize(tester);

    ExploreTile? tapped;
    final tile = SearchMockData.exploreTiles.first;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExploreGrid(
            tiles: SearchMockData.exploreTiles,
            selectedChip: ExploreChipId.all,
            onChipSelected: (_) {},
            onTileTap: (value) => tapped = value,
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(Key('explore-tile-${tile.id}')));
    await tester.pump();

    expect(tapped?.id, tile.id);
  });

  testWidgets('loading explore keeps chips and shows skeletons', (
    tester,
  ) async {
    await setPhoneSize(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ExploreGrid(
            tiles: const [],
            selectedChip: ExploreChipId.all,
            isLoading: true,
            onChipSelected: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('All'), findsOneWidget);
    expect(find.text('Shops'), findsOneWidget);
    expect(find.byKey(const Key('explore-skeleton')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('API search loading uses explore skeletons not a spinner', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final gate = Completer<DiscoveryResult>();
    addTearDown(() {
      if (!gate.isCompleted) {
        gate.complete(const DiscoveryResult());
      }
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storiesProvider.overrideWith((ref, following) async => const []),
          messagesUnreadBadgeProvider.overrideWith((ref) => 0),
          sharedPreferencesProvider.overrideWithValue(prefs),
          customerMainTabIndexProvider.overrideWith(
            _SearchTabActiveNotifier.new,
          ),
          discoveryResultProvider.overrideWith((ref, params) => gate.future),
        ],
        child: const MaterialApp(home: Scaffold(body: SearchScreen())),
      ),
    );
    await tester.pump();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.byKey(const Key('explore-skeleton')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  for (final count in [0, 1]) {
    testWidgets('explore with $count shops has no broken rows', (tester) async {
      await setPhoneSize(tester);
      final shops = SearchMockData.exploreTiles
          .where((tile) => tile.kind == ExploreTileKind.shop)
          .take(count)
          .toList();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExploreGrid(
              tiles: shops,
              selectedChip: ExploreChipId.all,
              onChipSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(ExploreRail), findsNothing);
      expect(find.byType(ExploreNewNearbyRow), findsNothing);
      expect(
        find.byKey(const Key('explore-grid')),
        count == 0 ? findsNothing : findsOneWidget,
      );
    });
  }
}
