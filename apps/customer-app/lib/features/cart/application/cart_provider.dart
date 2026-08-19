import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../products/data/product_models.dart';
import '../data/cart_formatters.dart';
import '../data/cart_mock_data.dart';
import '../data/cart_models.dart';

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    ref.keepAlive();
    return const CartState(items: CartMockData.initialItems);
  }

  void addProduct(ProductDetail product, {int quantity = 1}) {
    final unitPrice = CartFormatters.parseInr(product.salePrice);
    final mrp = CartFormatters.parseInr(product.mrp);
    final lineKey = '${product.seller.shopId}::${product.id}';

    final items = List<CartLineItem>.from(state.items);
    final existingIndex = items.indexWhere(
      (item) => item.lineKey == lineKey,
    );

    if (existingIndex >= 0) {
      final existing = items[existingIndex];
      items[existingIndex] = existing.copyWith(
        quantity: existing.quantity + quantity,
      );
    } else {
      items.add(
        CartLineItem(
          productId: product.id,
          productName: product.name,
          sellerId: product.seller.shopId,
          sellerName: product.seller.name,
          unitPrice: unitPrice,
          mrp: mrp,
          quantity: quantity,
          imageColor: product.imageColor,
          placeholderIcon: product.placeholderIcon,
          imageUrl: product.imageUrl,
        ),
      );
    }

    state = state.copyWith(items: items);
  }

  void incrementQuantity(String lineKey) {
    _updateQuantity(
      lineKey,
      (item) => item.copyWith(quantity: item.quantity + 1),
    );
  }

  void decrementQuantity(String lineKey) {
    final item = state.items.firstWhere((entry) => entry.lineKey == lineKey);
    if (item.quantity <= 1) {
      removeItem(lineKey);
      return;
    }
    _updateQuantity(
      lineKey,
      (entry) => entry.copyWith(quantity: entry.quantity - 1),
    );
  }

  void removeItem(String lineKey) {
    state = state.copyWith(
      items: state.items.where((item) => item.lineKey != lineKey).toList(),
    );
  }

  void toggleCoupon() {
    state = state.copyWith(couponApplied: !state.couponApplied);
  }

  void clearCart() {
    state = const CartState();
  }

  void _updateQuantity(
    String lineKey,
    CartLineItem Function(CartLineItem item) transform,
  ) {
    final updated = state.items.map((item) {
      if (item.lineKey == lineKey) {
        return transform(item);
      }
      return item;
    }).toList();

    state = state.copyWith(
      items: updated,
    );
  }
}
