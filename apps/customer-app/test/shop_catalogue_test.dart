import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/widgets/skeleton.dart';
import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/catalog/application/catalog_provider.dart';
import 'package:customer_app/features/shops/data/shop_catalogue_mock_data.dart';
import 'package:customer_app/features/shops/data/shop_catalogue_models.dart';
import 'package:customer_app/features/shops/presentation/shop_catalogue_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/customer_test_harness.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = false;
  });

  test('electronics catalogue groups existing shop products by category', () {
    final catalogue = ShopCatalogueMockData.forShop('shiv-electronics');

    expect(catalogue.shop.name, 'Shiv Electronics');
    expect(catalogue.showVegFilter, isFalse);
    expect(
      catalogue.categories.map((category) => category.label),
      containsAll(['All', 'Mobiles', 'Appliances']),
    );
    expect(
      catalogue.products.map((product) => product.name),
      containsAll(['iPhone 15 128GB', 'O General 2 Ton Split AC']),
    );
  });

  test('grocery catalogue supports veg filtering and extras', () {
    final catalogue = ShopCatalogueMockData.forShop('smart-bazaar');
    expect(catalogue.showVegFilter, isTrue);
    expect(
      catalogue.categories.map((category) => category.label),
      containsAll(['All', 'Noodles', 'Vegetables']),
    );

    final vegOnly = ShopCatalogueQuery.apply(
      products: catalogue.products,
      vegOnly: true,
    );
    expect(vegOnly, isNotEmpty);
    expect(vegOnly.every((product) => product.isVeg == true), isTrue);

    final noodles = ShopCatalogueQuery.apply(
      products: catalogue.products,
      categoryId: 'noodles',
    );
    expect(noodles, isNotEmpty);
    expect(noodles.every((product) => product.categoryId == 'noodles'), isTrue);
  });

  test('catalogue query sorts by price and matches search', () {
    final catalogue = ShopCatalogueMockData.forShop('smart-bazaar');
    final sorted = ShopCatalogueQuery.apply(
      products: catalogue.products,
      sort: CatalogueSortType.priceLowToHigh,
    );
    expect(sorted.first.saleAmount <= sorted.last.saleAmount, isTrue);

    final maggi = ShopCatalogueQuery.apply(
      products: catalogue.products,
      query: 'maggi',
    );
    expect(maggi, isNotEmpty);
    expect(maggi.first.name.toLowerCase(), contains('maggi'));
  });

  testWidgets('catalogue screen renders shop products and actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopCatalogueScreen(shopId: 'shiv-electronics'),
    );
    await tester.pump();

    expect(find.text('Shiv Electronics'), findsWidgets);
    expect(find.textContaining('Delivering to'), findsOneWidget);
    expect(find.text('Filters'), findsOneWidget);
    expect(find.text('Sort'), findsOneWidget);
    expect(find.text('ADD'), findsWidgets);
    expect(find.text('iPhone 15 128GB'), findsOneWidget);
    expect(find.text('View Cart'), findsOneWidget);
    expect(find.byKey(const Key('shop-catalogue-view-cart')), findsOneWidget);
  });

  testWidgets('view cart appears after adding a product from this shop', (
    tester,
  ) async {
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
          home: ShopCatalogueScreen(shopId: 'shiv-electronics'),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('View Cart'), findsNothing);

    await tester.tap(find.text('ADD').first);
    await tester.pump();

    expect(
      container.read(cartProvider).itemCountForSeller('shiv-electronics'),
      1,
    );
    expect(find.text('View Cart'), findsOneWidget);
    expect(find.byKey(const Key('shop-catalogue-view-cart')), findsOneWidget);
  });

  testWidgets('catalogue loading keeps chrome skeletons not a spinner', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final gate = Completer<ShopCatalogueBundle>();
    addTearDown(() {
      if (!gate.isCompleted) {
        gate.completeError(StateError('unused'));
      }
    });

    await pumpCustomerMaterialApp(
      tester,
      home: const ShopCatalogueScreen(shopId: 'shop-1'),
      overrides: [
        vendorShopCatalogueProvider.overrideWith((ref, shopId) => gate.future),
      ],
    );
    await tester.pump();

    expect(find.byType(SkeletonDetailChrome), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
