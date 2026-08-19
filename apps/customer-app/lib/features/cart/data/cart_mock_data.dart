import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'cart_models.dart';

abstract final class CartMockData {
  static const initialItems = [
    CartLineItem(
      productId: 'o-general-ac',
      productName: 'O General 2 Ton Split AC',
      sellerId: 'shiv-electronics',
      sellerName: 'Shiv Electronics',
      unitPrice: 47499,
      mrp: 64990,
      quantity: 1,
      imageColor: Color(0xFFE2E8F0),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=400&q=80',
    ),
    CartLineItem(
      productId: 'galaxy-a54',
      productName: 'Galaxy A54',
      sellerId: 'ravi-electronics',
      sellerName: 'Ravi Electronics',
      unitPrice: 12499,
      mrp: 16999,
      quantity: 1,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl:
          'https://images.unsplash.com/photo-1610945415295-d9bbf078e59c?w=400&q=80',
    ),
    CartLineItem(
      productId: 'wireless-earbuds',
      productName: 'Wireless Earbuds',
      sellerId: 'ravi-electronics',
      sellerName: 'Ravi Electronics',
      unitPrice: 1999,
      mrp: 2999,
      quantity: 2,
      imageColor: Color(0xFF475569),
      placeholderIcon: LucideIcons.headphones,
      imageUrl:
          'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=400&q=80',
    ),
    CartLineItem(
      productId: 'butter-chicken',
      productName: 'Butter Chicken',
      sellerId: 'punjabi-dhaba',
      sellerName: 'Punjabi Dhaba',
      unitPrice: 320,
      mrp: 320,
      quantity: 1,
      imageColor: Color(0xFFB45309),
      placeholderIcon: LucideIcons.utensils,
      imageUrl:
          'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=400&q=80',
    ),
  ];
}
