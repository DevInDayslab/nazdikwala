import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/catalog/application/catalog_provider.dart';
import 'package:customer_app/features/shops/data/shop_catalogue_mock_data.dart';
import 'package:customer_app/features/products/data/product_detail_resolver.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:customer_app/features/products/presentation/product_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/session_prefs.dart';
import 'support/customer_test_harness.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  test('API mode does not use mock slug catalogs', () {
    expect(
      localProductForRoute(productId: 'iphone-15', useApi: true),
      isNull,
    );
    expect(
      localProductForRoute(productId: 'iphone-15', useApi: false)?.id,
      'iphone-15',
    );
  });

  test('similarTo returns other products from the same shop', () {
    final similar = ProductsMockData.similarTo('iphone-15');

    expect(similar, isNotEmpty);
    expect(similar.every((item) => item.id != 'iphone-15'), isTrue);
    expect(
      similar.every((item) => item.seller.shopId == 'shiv-electronics'),
      isTrue,
    );
  });

  test('youMightAlsoLike prefers products from other shops', () {
    final alsoLike = ProductsMockData.youMightAlsoLike('iphone-15');

    expect(alsoLike, isNotEmpty);
    expect(alsoLike.every((item) => item.id != 'iphone-15'), isTrue);
    expect(
      alsoLike.where((item) => item.seller.shopId != 'shiv-electronics'),
      isNotEmpty,
    );
  });

  test('similarTo is empty for an unknown product', () {
    expect(ProductsMockData.similarTo('missing-product'), isEmpty);
  });

  test(
    'detail routes sit outside the home shell so sibling pushes stay unique',
    () {
      expect(
        AppRoutes.productDetailPath('running-shoes'),
        '/products/running-shoes',
      );
      expect(AppRoutes.shopDetailPath('smart-bazaar'), '/shops/smart-bazaar');
      expect(
        AppRoutes.shopCataloguePath('smart-bazaar'),
        '/shop-catalogue/smart-bazaar',
      );
    },
  );

  testWidgets('product detail renders Nazdikwala PDP content', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);
    container.read(cartProvider.notifier).clearCart();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: ProductDetailScreen(productId: 'running-shoes'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Running Shoes'), findsWidgets);
    expect(find.text('₹3,499'), findsWidgets);
    expect(find.byKey(const Key('product-detail-hero-title')), findsOneWidget);
    expect(find.byKey(const Key('product-detail-back')), findsOneWidget);
    expect(find.byKey(const Key('product-detail-wishlist')), findsOneWidget);
    expect(find.byKey(const Key('product-detail-share')), findsOneWidget);
    expect(find.byKey(const Key('product-detail-rating')), findsOneWidget);
    expect(find.text('4.7 (56)'), findsOneWidget);
    expect(find.text('View all Fresh Mart products'), findsOneWidget);
    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.text('Similar Products'), findsOneWidget);
    expect(find.text('You might also like'), findsOneWidget);
    expect(find.text('7-day replacement'), findsOneWidget);

    expect(container.read(cartProvider).totalItemCount, 0);

    await tester.tap(find.text('Add to Cart'));
    await tester.pump();

    expect(container.read(cartProvider).totalItemCount, 1);
    expect(find.text('View Cart'), findsOneWidget);
    expect(find.byKey(const Key('product-detail-qty')), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.byKey(const Key('product-detail-qty-increment')));
    await tester.pump();

    expect(container.read(cartProvider).totalItemCount, 2);
    expect(find.byKey(const Key('product-detail-qty')), findsOneWidget);

    await tester.tap(find.byKey(const Key('product-detail-qty-decrement')));
    await tester.pump();

    expect(container.read(cartProvider).totalItemCount, 1);
    expect(find.text('View Cart'), findsOneWidget);

    await tester.tap(find.byKey(const Key('product-detail-qty-decrement')));
    await tester.pump();

    expect(container.read(cartProvider).totalItemCount, 0);
    expect(find.text('Add to Cart'), findsOneWidget);
    expect(find.byKey(const Key('product-detail-qty')), findsNothing);
  });

  testWidgets('opening a shop catalogue from product detail does not crash', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await prefsWithCompletedSession();
    final router = createAppRouter(prefs: prefs);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          vendorShopCatalogueProvider.overrideWith((ref, shopId) async {
            final catalogue = ShopCatalogueMockData.forShop(shopId);
            return ShopCatalogueBundle(
              shop: catalogue.shop,
              catalogue: catalogue,
            );
          }),
        ],
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    router.go(AppRoutes.productDetailPath('running-shoes'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('View all Fresh Mart products'), findsOneWidget);

    await tester.tap(find.text('View all Fresh Mart products'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    expect(find.text('Fresh Mart'), findsWidgets);
    expect(find.text('Filters'), findsOneWidget);
  });

  testWidgets('unknown product shows not-found state', (tester) async {
    await pumpCustomerMaterialApp(
      tester,
      home: const ProductDetailScreen(productId: 'does-not-exist'),
    );
    await tester.pump();

    expect(find.text('Product not found'), findsOneWidget);
  });
}
