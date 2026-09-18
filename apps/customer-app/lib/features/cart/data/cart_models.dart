import 'package:flutter/material.dart';

class CartLineItem {
  const CartLineItem({
    required this.productId,
    required this.productName,
    required this.sellerId,
    required this.sellerName,
    required this.unitPrice,
    required this.mrp,
    required this.quantity,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String productId;
  final String productName;
  final String sellerId;
  final String sellerName;
  final int unitPrice;
  final int mrp;
  final int quantity;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;

  int get lineTotal => unitPrice * quantity;
  int get lineSavings => (mrp - unitPrice) * quantity;

  CartLineItem copyWith({int? quantity}) {
    return CartLineItem(
      productId: productId,
      productName: productName,
      sellerId: sellerId,
      sellerName: sellerName,
      unitPrice: unitPrice,
      mrp: mrp,
      quantity: quantity ?? this.quantity,
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      imageUrl: imageUrl,
    );
  }

  String get lineKey => '$sellerId::$productId';
}

/// Last write wins. Duplicate rows are racing PUT leftovers, not extra qty.
List<CartLineItem> collapseCartLines(List<CartLineItem> items) {
  if (items.length <= 1) return items;
  final byKey = <String, CartLineItem>{};
  for (final item in items) {
    byKey[item.lineKey] = item;
  }
  return byKey.values.toList();
}

class CartSellerGroup {
  const CartSellerGroup({
    required this.sellerId,
    required this.sellerName,
    required this.items,
  });

  final String sellerId;
  final String sellerName;
  final List<CartLineItem> items;

  int get itemTotal => items.fold(0, (sum, item) => sum + item.lineTotal);
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  int get totalMrp =>
      items.fold(0, (sum, item) => sum + (item.mrp * item.quantity));
  int get totalSavings => items.fold(0, (sum, item) => sum + item.lineSavings);
}

class AppliedCoupon {
  const AppliedCoupon({
    required this.code,
    required this.label,
    required this.discountMinor,
    required this.vendorId,
    this.discountType,
  });

  final String code;
  final String label;
  final int discountMinor;
  final String vendorId;
  final String? discountType;

  int get discountRupees => (discountMinor / 100).round();
}

class CartState {
  const CartState({
    this.items = const [],
    this.appliedCoupon,
    this.syncError,
  });

  factory CartState.collapsed({
    required List<CartLineItem> items,
    AppliedCoupon? appliedCoupon,
    String? syncError,
  }) {
    return CartState(
      items: collapseCartLines(items),
      appliedCoupon: appliedCoupon,
      syncError: syncError,
    );
  }

  final List<CartLineItem> items;
  final AppliedCoupon? appliedCoupon;
  final String? syncError;

  bool get couponApplied => appliedCoupon != null;

  bool get isEmpty => items.isEmpty;

  int get totalItemCount => items.fold(0, (sum, item) => sum + item.quantity);

  int get subtotal => items.fold(0, (sum, item) => sum + item.lineTotal);

  int get totalMrp =>
      items.fold(0, (sum, item) => sum + (item.mrp * item.quantity));

  int get totalSavings => items.fold(0, (sum, item) => sum + item.lineSavings);

  int get grandTotal =>
      (subtotal - (appliedCoupon?.discountMinor ?? 0)).clamp(0, 1 << 31);

  int quantityFor({required String sellerId, required String productId}) {
    final key = '$sellerId::$productId';
    for (final item in items) {
      if (item.lineKey == key) return item.quantity;
    }
    return 0;
  }

  int itemCountForSeller(String sellerId) {
    return items
        .where((item) => item.sellerId == sellerId)
        .fold(0, (sum, item) => sum + item.quantity);
  }

  int subtotalForSeller(String sellerId) {
    return items
        .where((item) => item.sellerId == sellerId)
        .fold(0, (sum, item) => sum + item.lineTotal);
  }

  List<CartSellerGroup> get sellerGroups {
    final groups = <String, List<CartLineItem>>{};
    for (final item in items) {
      groups.putIfAbsent(item.sellerId, () => []).add(item);
    }

    return groups.entries
        .map(
          (entry) => CartSellerGroup(
            sellerId: entry.key,
            sellerName: entry.value.first.sellerName,
            items: entry.value,
          ),
        )
        .toList();
  }

  CartState copyWith({
    List<CartLineItem>? items,
    AppliedCoupon? appliedCoupon,
    bool clearCoupon = false,
    String? syncError,
    bool clearSyncError = false,
  }) {
    return CartState(
      items: items != null ? collapseCartLines(items) : this.items,
      appliedCoupon: clearCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      syncError: clearSyncError ? null : (syncError ?? this.syncError),
    );
  }
}
