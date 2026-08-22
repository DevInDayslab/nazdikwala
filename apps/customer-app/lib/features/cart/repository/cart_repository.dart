import '../data/cart_models.dart';

abstract class CartRepository {
  Future<CartState?> getCart();

  Future<CartState> replaceCart({
    required String vendorId,
    required List<CartLineItem> items,
  });
}
