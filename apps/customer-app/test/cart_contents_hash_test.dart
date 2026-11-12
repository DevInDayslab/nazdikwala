import 'package:customer_app/features/cart/data/cart_contents_hash.dart';
import 'package:customer_app/features/cart/data/cart_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

void main() {
  test('cart contents hash is stable for seller lines', () {
    const sellerId = 'shop-a';
    final items = [
      CartLineItem(
        productId: 'p2',
        productName: 'B',
        sellerId: sellerId,
        sellerName: 'Shop',
        unitPrice: 10,
        mrp: 12,
        quantity: 2,
        imageColor: Color(0xFFE2E8F0),
        placeholderIcon: LucideIcons.package,
      ),
      CartLineItem(
        productId: 'p1',
        productName: 'A',
        sellerId: sellerId,
        sellerName: 'Shop',
        unitPrice: 5,
        mrp: 6,
        quantity: 1,
        imageColor: Color(0xFFE2E8F0),
        placeholderIcon: LucideIcons.package,
      ),
      CartLineItem(
        productId: 'other',
        productName: 'X',
        sellerId: 'shop-b',
        sellerName: 'Other',
        unitPrice: 1,
        mrp: 1,
        quantity: 9,
        imageColor: Color(0xFFE2E8F0),
        placeholderIcon: LucideIcons.package,
      ),
    ];

    final h1 = cartContentsHashForSeller(items, sellerId);
    final h2 = cartContentsHashForSeller(
      [
        items[1],
        items[0],
      ],
      sellerId,
    );
    expect(h1, h2);
    expect(cartContentsHashForSeller(items, 'shop-b'), isNot(h1));
  });
}
