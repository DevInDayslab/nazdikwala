import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../data/cart_models.dart';
import '../repository/cart_repository.dart';

class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<CartState?> getCart() async {
    final body = await _apiClient.getJson('/v1/cart');
    final items = body['items'] as List<dynamic>? ?? [];
    if (items.isEmpty) {
      return const CartState();
    }

    return CartState.collapsed(
      items: items
          .map((item) => _lineFromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  Future<CartState> replaceCart({
    required String vendorId,
    required List<CartLineItem> items,
  }) async {
    final body = await _apiClient.putJson(
      '/v1/cart',
      body: {
        'vendorId': vendorId,
        'items': items
            .map(
              (item) => {
                'productId': item.productId,
                'quantity': item.quantity,
              },
            )
            .toList(),
      },
    );

    final responseItems = body['items'] as List<dynamic>? ?? [];
    return CartState.collapsed(
      items: responseItems
          .map((item) => _lineFromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  CartLineItem _lineFromJson(Map<String, dynamic> json) {
    final sellerId = json['sellerId'] as String? ?? '';
    return CartLineItem(
      productId: json['productId'] as String,
      productName: json['productName'] as String? ?? 'Product',
      sellerId: sellerId,
      sellerName: json['sellerName'] as String? ?? 'Shop',
      unitPrice: _minorToRupee(json['unitPriceMinor']),
      mrp: _minorToRupee(json['mrpMinor']),
      quantity: (json['quantity'] as num?)?.round() ?? 1,
      imageColor: _colorFor(sellerId),
      placeholderIcon: LucideIcons.package,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  int _minorToRupee(dynamic value) {
    if (value is num) {
      return (value / 100).round();
    }
    return 0;
  }

  Color _colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    const palette = [
      Color(0xFF7C2D12),
      Color(0xFF065F46),
      Color(0xFF334155),
      Color(0xFF7C3AED),
      Color(0xFF1D4ED8),
      Color(0xFFBE123C),
    ];
    return palette[hash % palette.length];
  }
}
