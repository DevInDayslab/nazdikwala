import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/session_guard.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../products/data/product_models.dart';
import '../application/cart_repository_provider.dart';
import '../application/coupon_repository_provider.dart';
import '../data/cart_contents_hash.dart';
import '../data/cart_formatters.dart';
import '../data/cart_local_store.dart';
import '../data/cart_mock_data.dart';
import '../data/cart_models.dart';
import '../data/coupon_repository.dart';

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

class CartNotifier extends Notifier<CartState> {
  CartLocalStore get _store => ref.read(cartLocalStoreProvider);

  /// In-memory only: last successful `PUT /v1/cart` payload per shop.
  final Map<String, String> _serverCartHashBySeller = {};

  bool get isApiEnabled => AppConfig.useApi;

  bool get canValidateCoupons =>
      AppConfig.useApi && ref.read(onboardingProvider).isAuthenticated;

  @override
  CartState build() {
    ref.keepAlive();
    final saved = _readSavedCart();
    if (saved != null) return saved;
    if (!AppConfig.useApi) {
      return const CartState(items: CartMockData.initialItems);
    }
    return const CartState();
  }

  CartState? _readSavedCart() {
    try {
      return _store.load();
    } catch (_) {
      return null;
    }
  }

  void _persist() {
    final snapshot = state;
    Future<void>(() async {
      try {
        await _store.save(snapshot);
      } catch (_) {
        // Tests without SharedPreferences keep an in-memory cart.
      }
    });
  }

  void addProduct(ProductDetail product, {int quantity = 1}) {
    final unitPrice = CartFormatters.parseInr(product.salePrice);
    final mrp = CartFormatters.parseInr(product.mrp);
    final lineKey = '${product.seller.shopId}::${product.id}';

    final items = List<CartLineItem>.from(state.items);
    final existingIndex = items.indexWhere((item) => item.lineKey == lineKey);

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

    state = state.copyWith(items: items, clearSyncError: true);
    _invalidateServerCartSync(product.seller.shopId);
    _persist();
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
    final existing = state.items
        .where((item) => item.lineKey == lineKey)
        .map((item) => item.sellerId)
        .firstOrNull;
    final remaining = state.items
        .where((item) => item.lineKey != lineKey)
        .toList();
    state = state.copyWith(items: remaining, clearSyncError: true);
    if (existing != null) {
      _invalidateServerCartSync(existing);
    }
    _persist();
  }

  void clearCoupon() {
    state = state.copyWith(clearCoupon: true);
    _persist();
  }

  Future<ValidatedCoupon> applyCoupon({
    required String code,
    required String vendorId,
    required String paymentMode,
    int deliveryFeeMinor = 0,
  }) async {
    if (!canValidateCoupons) {
      throw Exception('Sign in to apply coupons');
    }

    final subtotalMinor = state.subtotalForSeller(vendorId) * 100;
    final validated = await ref
        .read(couponRepositoryProvider)
        .validate(
          code: code,
          vendorId: vendorId,
          subtotalMinor: subtotalMinor,
          paymentMode: paymentMode,
          deliveryFeeMinor: deliveryFeeMinor,
        );

    state = state.copyWith(
      appliedCoupon: AppliedCoupon(
        code: validated.code,
        label: validated.label,
        discountMinor: validated.discountMinor,
        discountType: validated.discountType,
        vendorId: vendorId,
      ),
    );
    _persist();
    return validated;
  }

  Future<void> clearCart() async {
    state = const CartState();
    try {
      await _store.clear();
    } catch (_) {}
  }

  void removeSellerItems(String sellerId) {
    final remaining = state.items
        .where((item) => item.sellerId != sellerId)
        .toList();
    state = state.copyWith(items: remaining, clearSyncError: true);
    _persist();
  }

  void restoreSellerItems(List<CartLineItem> items) {
    if (items.isEmpty) return;
    final sellerId = items.first.sellerId;
    final remaining = state.items
        .where((item) => item.sellerId != sellerId)
        .toList();
    state = state.copyWith(
      items: [...remaining, ...items],
      clearSyncError: true,
    );
    _persist();
  }

  bool isSellerCartServerSynced(String sellerId) {
    final hash = cartContentsHashForSeller(state.items, sellerId);
    return _serverCartHashBySeller[sellerId] == hash;
  }

  /// Skips the network round-trip when checkout already synced this cart.
  ///
  /// Order placement passes [lines]: by then the shop has already been taken
  /// out of the local cart, so there is nothing left in [state] to send.
  Future<void> syncSellerCartIfNeeded(
    String sellerId, {
    List<CartLineItem>? lines,
  }) async {
    if (lines == null) {
      if (!isSellerCartServerSynced(sellerId)) await syncSellerCart(sellerId);
      return;
    }
    if (_serverCartHashBySeller[sellerId] ==
        cartContentsHashForSeller(lines, sellerId)) {
      return;
    }
    await ref
        .read(cartRepositoryProvider)
        .replaceCart(vendorId: sellerId, items: lines);
  }

  /// Pushes this shop's lines to the server so `POST /v1/orders` can read the cart.
  Future<void> syncSellerCart(String sellerId) async {
    if (!AppConfig.useApi) return;
    if (!ref.read(onboardingProvider).isAuthenticated) {
      throw const SessionExpiredException();
    }

    final sellerItems = state.items
        .where((item) => item.sellerId == sellerId)
        .toList();
    if (sellerItems.isEmpty) {
      throw Exception('No items found for this seller');
    }

    try {
      final cart = await ref
          .read(cartRepositoryProvider)
          .replaceCart(vendorId: sellerId, items: sellerItems);
      final otherItems = state.items
          .where((item) => item.sellerId != sellerId)
          .toList();
      final syncedItems = cart.items
          .where((item) => item.sellerId == sellerId)
          .toList();
      state = CartState.collapsed(
        items: [...otherItems, ...syncedItems],
        appliedCoupon: state.appliedCoupon,
      );
      _serverCartHashBySeller[sellerId] = cartContentsHashForSeller(
        state.items,
        sellerId,
      );
      _persist();
    } on Object catch (error) {
      state = state.copyWith(syncError: _errorMessage(error));
      rethrow;
    }
  }

  String _errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  void _invalidateServerCartSync(String sellerId) {
    _serverCartHashBySeller.remove(sellerId);
  }

  void _updateQuantity(
    String lineKey,
    CartLineItem Function(CartLineItem item) transform,
  ) {
    var updated = false;
    String? sellerId;
    final items = <CartLineItem>[];
    for (final item in state.items) {
      if (!updated && item.lineKey == lineKey) {
        sellerId = item.sellerId;
        items.add(transform(item));
        updated = true;
      } else if (item.lineKey != lineKey) {
        items.add(item);
      }
    }

    state = state.copyWith(items: items, clearSyncError: true);
    if (sellerId != null) {
      _invalidateServerCartSync(sellerId);
    }
    _persist();
  }
}
