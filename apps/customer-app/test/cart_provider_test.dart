import 'dart:convert';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/cart/data/cart_local_store.dart';
import 'package:customer_app/features/cart/data/cart_models.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'support/customer_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  Future<CartNotifier> cartOf(ProviderContainer container) async {
    final notifier = container.read(cartProvider.notifier);
    await notifier.clearCart();
    return notifier;
  }

  test('cart starts with dummy items for the loaded preview', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final cart = container.read(cartProvider);
    expect(cart.isEmpty, isFalse);
    expect(cart.items, isNotEmpty);
    expect(cart.sellerGroups.length, greaterThan(1));
  });

  test('addProduct accumulates multiple distinct products', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    expect(container.read(cartProvider).items, isEmpty);

    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('o-general-ac'));

    final items = container.read(cartProvider).items;
    expect(items.length, 2);
    expect(
      items.map((item) => item.productId),
      containsAll(['iphone-15', 'o-general-ac']),
    );
  });

  test('addProduct increments quantity for the same product', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    final product = ProductsMockData.detailFor('iphone-15');

    notifier.addProduct(product);
    notifier.addProduct(product);

    final items = container.read(cartProvider).items;
    expect(items.length, 1);
    expect(items.first.quantity, 2);
  });

  test('sellerGroups groups items by seller', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('o-general-ac'));
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));

    final cart = container.read(cartProvider);
    expect(cart.sellerGroups.length, 1);
    expect(cart.sellerGroups.first.sellerId, 'shiv-electronics');
    expect(cart.sellerGroups.first.itemCount, 2);
    expect(cart.sellerGroups.first.itemTotal, greaterThan(0));
  });

  test('sellerGroups separates items from different sellers', () {
    const cart = CartState(
      items: [
        CartLineItem(
          productId: 'o-general-ac',
          productName: 'O General 2 Ton Split AC',
          sellerId: 'shiv-electronics',
          sellerName: 'Shiv Electronics',
          unitPrice: 47499,
          mrp: 64990,
          quantity: 1,
          imageColor: Color(0xFFE2E8F0),
          placeholderIcon: LucideIcons.airVent,
        ),
        CartLineItem(
          productId: 'galaxy-a54',
          productName: 'Galaxy A54',
          sellerId: 'ravi-electronics',
          sellerName: 'Ravi Electronics',
          unitPrice: 12499,
          mrp: 16999,
          quantity: 1,
          imageColor: Color(0xFF1E293B),
          placeholderIcon: LucideIcons.smartphone,
        ),
      ],
    );

    expect(cart.sellerGroups.length, 2);
    expect(
      cart.sellerGroups.map((group) => group.sellerId),
      containsAll(['shiv-electronics', 'ravi-electronics']),
    );
    expect(cart.grandTotal, 47499 + 12499);
    expect(cart.totalSavings, greaterThan(0));
  });

  test('decrementQuantity removes item when quantity reaches zero', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));

    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.decrementQuantity(lineKey);

    expect(container.read(cartProvider).isEmpty, isTrue);
  });

  test('removeItem updates totals and seller groups', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('o-general-ac'));

    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.removeItem(lineKey);

    final cart = container.read(cartProvider);
    expect(cart.items.length, 1);
    expect(cart.totalItemCount, 1);
    expect(cart.sellerGroups.length, 1);
  });

  test('incrementQuantity updates line total and cart subtotal', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));

    final before = container.read(cartProvider).subtotal;
    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.incrementQuantity(lineKey);

    final after = container.read(cartProvider);
    expect(after.subtotal, greaterThan(before));
    expect(after.items.first.quantity, 2);
  });

  test('quantityFor and subtotalForSeller read seller lines', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('o-general-ac'));

    final cart = container.read(cartProvider);
    expect(
      cart.quantityFor(sellerId: 'shiv-electronics', productId: 'iphone-15'),
      1,
    );
    expect(
      cart.quantityFor(
        sellerId: 'shiv-electronics',
        productId: 'running-shoes',
      ),
      0,
    );
    expect(cart.subtotalForSeller('shiv-electronics'), greaterThan(0));
    expect(cart.itemCountForSeller('shiv-electronics'), 2);
    expect(cart.subtotalForSeller('missing-shop'), 0);
    expect(cart.itemCountForSeller('missing-shop'), 0);
  });

  test('addProduct keeps products from different vendors', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('running-shoes'));

    final cart = container.read(cartProvider);
    expect(cart.items.length, 2);
    expect(
      cart.items.map((item) => item.productId),
      containsAll(['iphone-15', 'running-shoes']),
    );
    expect(cart.sellerGroups.length, 2);
  });

  test('removeSellerItems leaves other shops in the cart', () async {
    final container = await createCustomerTestContainer();
    addTearDown(container.dispose);

    final notifier = await cartOf(container);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('running-shoes'));

    notifier.removeSellerItems('shiv-electronics');

    final cart = container.read(cartProvider);
    expect(cart.items.length, 1);
    expect(cart.items.single.productId, 'running-shoes');
    expect(cart.sellerGroups.single.sellerId, 'fresh-mart');
  });

  test('collapseCartLines keeps the last row per product', () {
    const seller = 'shop-1';
    CartLineItem line(int qty) => CartLineItem(
      productId: 'butter-chicken',
      productName: 'Butter Chicken',
      sellerId: seller,
      sellerName: 'Punjabi Dhaba',
      unitPrice: 220,
      mrp: 260,
      quantity: qty,
      imageColor: Color(0xFF7C2D12),
      placeholderIcon: LucideIcons.package,
    );

    final collapsed = collapseCartLines([line(9), line(10), line(12)]);
    expect(collapsed.length, 1);
    expect(collapsed.single.quantity, 12);
  });

  group('local persistence', () {
    test(
      'cart reloads from SharedPreferences after provider dispose',
      () async {
        AppConfig.useApiOverride = true;

        final prefs = await mockCustomerPrefs();
        final container = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(container.dispose);

        final notifier = container.read(cartProvider.notifier);
        await notifier.clearCart();
        notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        container.dispose();

        final reloaded = ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        addTearDown(reloaded.dispose);

        final cart = reloaded.read(cartProvider);
        expect(cart.items, hasLength(1));
        expect(cart.items.single.productId, 'iphone-15');
      },
    );

    test('cart local store round-trips line items', () async {
      final prefs = await mockCustomerPrefs();
      final store = CartLocalStore(prefs);

      const cart = CartState(
        items: [
          CartLineItem(
            productId: 'iphone-15',
            productName: 'iPhone 15',
            sellerId: 'shiv-electronics',
            sellerName: 'Shiv Electronics',
            unitPrice: 72999,
            mrp: 79900,
            quantity: 2,
            imageColor: Color(0xFF334155),
            placeholderIcon: LucideIcons.smartphone,
            imageUrl: 'https://example.com/iphone.png',
          ),
        ],
      );

      await store.save(cart);
      final loaded = store.load();

      expect(loaded, isNotNull);
      expect(loaded!.items, hasLength(1));
      expect(loaded.items.first.quantity, 2);
      expect(loaded.items.first.imageUrl, 'https://example.com/iphone.png');
    });
  });
}
