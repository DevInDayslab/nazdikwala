import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../products/data/product_models.dart';
import '../application/cart_repository_provider.dart';
import '../application/coupon_repository_provider.dart';
import '../data/coupon_repository.dart';
import '../data/cart_formatters.dart';
import '../data/cart_mock_data.dart';
import '../data/cart_models.dart';

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);

class CartNotifier extends Notifier<CartState> {
  String? _lastVendorId;
  int _revision = 0;
  int _syncedRevision = 0;
  bool _flushing = false;

  bool get isApiEnabled => AppConfig.useApi;
  bool get canSyncWithBackend =>
      AppConfig.useApi && ref.read(onboardingProvider).isAuthenticated;

  bool get _isDirty => _revision != _syncedRevision;

  @override
  CartState build() {
    ref.keepAlive();
    ref.listen(onboardingProvider, (previous, next) {
      if (!AppConfig.useApi) return;
      if (next.isAuthenticated && previous?.isAuthenticated != true) {
        Future.microtask(() async {
          if (_isDirty) {
            await _flush();
          } else {
            await refreshFromApi();
          }
        });
      }
      if (!next.isAuthenticated && previous?.isAuthenticated == true) {
        _lastVendorId = null;
        _revision = 0;
        _syncedRevision = 0;
        state = const CartState();
      }
    });

    if (AppConfig.useApi) {
      if (ref.read(onboardingProvider).isAuthenticated) {
        Future.microtask(refreshFromApi);
      }
      return const CartState();
    }
    return const CartState(items: CartMockData.initialItems);
  }

  Future<void> refreshFromApi() async {
    if (!canSyncWithBackend || _isDirty) return;

    final revision = _revision;
    try {
      final cart = await ref.read(cartRepositoryProvider).getCart();
      if (_revision != revision) return;
      if (cart != null) {
        if (cart.items.isNotEmpty) {
          _lastVendorId = cart.items.first.sellerId;
        }
        _syncedRevision = revision;
        state = cart.copyWith(clearSyncError: true);
      } else {
        _syncedRevision = revision;
        state = const CartState();
      }
    } on Object catch (error) {
      if (_revision != revision) return;
      state = state.copyWith(syncError: _errorMessage(error));
    }
  }

  void _markDirty() {
    _revision++;
    Future.microtask(_flush);
  }

  Future<void> _flush() async {
    if (!canSyncWithBackend || _flushing) return;
    _flushing = true;
    try {
      while (_isDirty) {
        final revision = _revision;
        final vendorId = state.items.isNotEmpty
            ? state.items.first.sellerId
            : _lastVendorId;
        if (vendorId == null || vendorId.isEmpty) {
          _syncedRevision = revision;
          break;
        }

        final snapshot = List<CartLineItem>.from(state.items);
        try {
          final cart = await ref.read(cartRepositoryProvider).replaceCart(
                vendorId: vendorId,
                items: snapshot,
              );
          if (_revision != revision) continue;
          if (cart.items.isNotEmpty) {
            _lastVendorId = cart.items.first.sellerId;
          }
          _syncedRevision = revision;
          state = cart.copyWith(clearSyncError: true);
        } on Object catch (error) {
          if (_revision != revision) continue;
          state = state.copyWith(syncError: _errorMessage(error));
          break;
        }
      }
    } finally {
      _flushing = false;
      if (_isDirty && canSyncWithBackend) {
        Future.microtask(_flush);
      }
    }
  }

  String _errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  String? conflictingSellerName(String vendorId) {
    if (state.items.isEmpty) return null;
    for (final item in state.items) {
      if (item.sellerId != vendorId) return item.sellerName;
    }
    return null;
  }

  Future<void> replaceCartThenAdd(
    ProductDetail product, {
    int quantity = 1,
  }) async {
    if (state.items.isNotEmpty) {
      _lastVendorId = state.items.first.sellerId;
    }
    state = const CartState();
    _markDirty();
    await _flush();
    addProduct(product, quantity: quantity);
  }

  void addProduct(ProductDetail product, {int quantity = 1}) {
    if (state.items.any((item) => item.sellerId != product.seller.shopId)) {
      return;
    }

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

    _lastVendorId = product.seller.shopId;
    state = state.copyWith(items: items, clearSyncError: true);
    _markDirty();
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
    if (state.items.isNotEmpty) {
      _lastVendorId = state.items.first.sellerId;
    }
    state = state.copyWith(
      items: state.items.where((item) => item.lineKey != lineKey).toList(),
      clearSyncError: true,
    );
    _markDirty();
  }

  void clearCoupon() {
    state = state.copyWith(clearCoupon: true);
  }

  Future<ValidatedCoupon> applyCoupon({
    required String code,
    required String vendorId,
    required String paymentMode,
    int deliveryFeeMinor = 0,
  }) async {
    if (!canSyncWithBackend) {
      throw Exception('Sign in to apply coupons');
    }

    final subtotalMinor = state.subtotalForSeller(vendorId) * 100;
    final validated = await ref.read(couponRepositoryProvider).validate(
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
      ),
    );
    return validated;
  }

  void clearCart() {
    if (state.items.isNotEmpty) {
      _lastVendorId = state.items.first.sellerId;
    }
    state = const CartState();
    _markDirty();
  }

  void removeSellerItems(String sellerId) {
    if (state.items.any((item) => item.sellerId == sellerId)) {
      _lastVendorId = sellerId;
    }
    state = state.copyWith(
      items: state.items.where((item) => item.sellerId != sellerId).toList(),
      clearSyncError: true,
    );
    _markDirty();
  }

  /// Sync only one seller's lines to the single-vendor backend cart.
  Future<void> syncSellerCart(String sellerId) async {
    if (!canSyncWithBackend) return;
    final sellerItems =
        state.items.where((item) => item.sellerId == sellerId).toList();
    if (sellerItems.isEmpty) {
      throw Exception('No items found for this seller');
    }

    final revision = _revision;
    try {
      final cart = await ref.read(cartRepositoryProvider).replaceCart(
            vendorId: sellerId,
            items: sellerItems,
          );
      if (_revision != revision) return;
      _lastVendorId = sellerId;
      _syncedRevision = revision;
      final otherItems =
          state.items.where((item) => item.sellerId != sellerId).toList();
      state = CartState.collapsed(
        items: [...otherItems, ...cart.items],
        appliedCoupon: state.appliedCoupon,
      );
    } on Object catch (error) {
      state = state.copyWith(syncError: _errorMessage(error));
      rethrow;
    }
  }

  void _updateQuantity(
    String lineKey,
    CartLineItem Function(CartLineItem item) transform,
  ) {
    var updated = false;
    final items = <CartLineItem>[];
    for (final item in state.items) {
      if (!updated && item.lineKey == lineKey) {
        items.add(transform(item));
        updated = true;
      } else if (item.lineKey != lineKey) {
        items.add(item);
      }
    }

    state = state.copyWith(items: items, clearSyncError: true);
    _markDirty();
  }
}
