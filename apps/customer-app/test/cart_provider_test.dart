import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/cart/data/cart_models.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('addProduct accumulates multiple distinct products', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(cartProvider).items, isEmpty);

    final notifier = container.read(cartProvider.notifier);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('running-shoes'));

    final items = container.read(cartProvider).items;
    expect(items.length, 2);
    expect(items.map((item) => item.productId), containsAll(['iphone-15', 'running-shoes']));
  });

  test('addProduct increments quantity for the same product', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
    final product = ProductsMockData.detailFor('iphone-15');

    notifier.addProduct(product);
    notifier.addProduct(product);

    final items = container.read(cartProvider).items;
    expect(items.length, 1);
    expect(items.first.quantity, 2);
  });

  test('sellerGroups groups items by seller', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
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

  test('decrementQuantity removes item when quantity reaches zero', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));

    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.decrementQuantity(lineKey);

    expect(container.read(cartProvider).isEmpty, isTrue);
  });

  test('removeItem updates totals and seller groups', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));
    notifier.addProduct(ProductsMockData.detailFor('running-shoes'));

    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.removeItem(lineKey);

    final cart = container.read(cartProvider);
    expect(cart.items.length, 1);
    expect(cart.totalItemCount, 1);
    expect(cart.sellerGroups.length, 1);
  });

  test('incrementQuantity updates line total and cart subtotal', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(cartProvider.notifier);
    notifier.addProduct(ProductsMockData.detailFor('iphone-15'));

    final before = container.read(cartProvider).subtotal;
    final lineKey = container.read(cartProvider).items.first.lineKey;
    notifier.incrementQuantity(lineKey);

    final after = container.read(cartProvider);
    expect(after.subtotal, greaterThan(before));
    expect(after.items.first.quantity, 2);
  });
}
