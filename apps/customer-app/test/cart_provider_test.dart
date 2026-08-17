import 'package:customer_app/features/cart/application/cart_provider.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
