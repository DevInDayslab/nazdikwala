import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import 'cart_models.dart';

const customerCartStorageKey = 'customer_cart_v1';

class CartLocalStore {
  CartLocalStore(this._prefs);

  final SharedPreferences _prefs;

  CartState? load() {
    if (!_prefs.containsKey(customerCartStorageKey)) {
      return null;
    }
    final raw = _prefs.getString(customerCartStorageKey);
    if (raw == null || raw.isEmpty) {
      return const CartState();
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final itemsJson = decoded['items'] as List<dynamic>? ?? [];
      final items = itemsJson
          .map(
            (item) => _lineFromJson(item as Map<String, dynamic>),
          )
          .toList();
      final couponJson = decoded['appliedCoupon'] as Map<String, dynamic>?;
      AppliedCoupon? coupon;
      if (couponJson != null) {
        coupon = AppliedCoupon(
          code: couponJson['code'] as String,
          label: couponJson['label'] as String,
          discountMinor: (couponJson['discountMinor'] as num).round(),
          vendorId: couponJson['vendorId'] as String,
          discountType: couponJson['discountType'] as String?,
        );
      }
      return CartState(items: items, appliedCoupon: coupon);
    } catch (_) {
      return const CartState();
    }
  }

  Future<void> save(CartState cart) {
    final payload = <String, dynamic>{
      'items': cart.items.map(_lineToJson).toList(),
    };
    final coupon = cart.appliedCoupon;
    if (coupon != null) {
      payload['appliedCoupon'] = {
        'code': coupon.code,
        'label': coupon.label,
        'discountMinor': coupon.discountMinor,
        'vendorId': coupon.vendorId,
        'discountType': coupon.discountType,
      };
    }
    return _prefs.setString(customerCartStorageKey, jsonEncode(payload));
  }

  Future<void> clear() => _prefs.remove(customerCartStorageKey);

  static Map<String, dynamic> _lineToJson(CartLineItem item) {
    return {
      'productId': item.productId,
      'productName': item.productName,
      'sellerId': item.sellerId,
      'sellerName': item.sellerName,
      'unitPrice': item.unitPrice,
      'mrp': item.mrp,
      'quantity': item.quantity,
      'imageColor': item.imageColor.toARGB32(),
      'imageUrl': item.imageUrl,
    };
  }

  static CartLineItem _lineFromJson(Map<String, dynamic> json) {
    return CartLineItem(
      productId: json['productId'] as String,
      productName: json['productName'] as String? ?? 'Product',
      sellerId: json['sellerId'] as String,
      sellerName: json['sellerName'] as String? ?? 'Shop',
      unitPrice: (json['unitPrice'] as num?)?.round() ?? 0,
      mrp: (json['mrp'] as num?)?.round() ?? 0,
      quantity: (json['quantity'] as num?)?.round() ?? 1,
      imageColor: Color((json['imageColor'] as num?)?.toInt() ?? 0xFFE2E8F0),
      placeholderIcon: LucideIcons.package,
      imageUrl: json['imageUrl'] as String?,
    );
  }
}

final cartLocalStoreProvider = Provider<CartLocalStore>((ref) {
  return CartLocalStore(ref.watch(sharedPreferencesProvider));
});
