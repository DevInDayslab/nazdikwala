import 'cart_models.dart';

/// Stable hash of product ids + quantities for a seller cart (server sync / idempotency).
String cartContentsHashForSeller(List<CartLineItem> items, String sellerId) {
  final sellerItems = items.where((item) => item.sellerId == sellerId).toList();
  return _cartContentsHash(sellerItems);
}

String _cartContentsHash(List<CartLineItem> items) {
  final sorted = [...items]
    ..sort((a, b) {
      final byProduct = a.productId.compareTo(b.productId);
      if (byProduct != 0) {
        return byProduct;
      }
      return a.quantity.compareTo(b.quantity);
    });
  final canonical = sorted
      .map((item) => '${item.productId}:${item.quantity}')
      .join('|');
  return _fnv1aHex(canonical);
}

String _fnv1aHex(String input) {
  const fnvPrime = 0x01000193;
  var hash = 0x811c9dc5;
  for (final unit in input.codeUnits) {
    hash ^= unit;
    hash = (hash * fnvPrime) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
