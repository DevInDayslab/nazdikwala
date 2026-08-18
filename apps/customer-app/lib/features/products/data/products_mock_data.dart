import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'product_models.dart';

abstract final class ProductsMockData {
  static ProductDetail detailFor(String id) {
    final product = _catalog[id];
    if (product == null) {
      throw ArgumentError('Unknown product id: $id');
    }
    return product;
  }

  static ProductDetail? tryDetailFor(String id) => _catalog[id];

  static const _shivSeller = ProductSellerInfo(
    shopId: 'shiv-electronics',
    name: 'Shiv Electronics',
    rating: 4.7,
    distance: '1.2 km away',
    imageColor: Color(0xFF334155),
    placeholderIcon: LucideIcons.tv,
    imageUrl:
        'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=200&q=80',
  );

  static const _raviSeller = ProductSellerInfo(
    shopId: 'ravi-electronics',
    name: 'Ravi Electronics',
    rating: 4.5,
    distance: '1.5 km away',
    imageColor: Color(0xFF1E293B),
    placeholderIcon: LucideIcons.smartphone,
    imageUrl:
        'https://images.unsplash.com/photo-1556742049-0cfed4f6a45d?w=200&q=80',
  );

  static const _smartBazaarSeller = ProductSellerInfo(
    shopId: 'smart-bazaar',
    name: 'Smart Bazaar',
    rating: 4.5,
    distance: '420 m away',
    imageColor: Color(0xFF7C2D12),
    placeholderIcon: LucideIcons.shoppingBasket,
    imageUrl:
        'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=200&q=80',
  );

  static const _freshMartSeller = ProductSellerInfo(
    shopId: 'fresh-mart',
    name: 'Fresh Mart',
    rating: 4.4,
    distance: '550 m away',
    imageColor: Color(0xFF065F46),
    placeholderIcon: LucideIcons.store,
    imageUrl:
        'https://images.unsplash.com/photo-1578916171728-46686e7418d8?w=200&q=80',
  );

  static final Map<String, ProductDetail> _catalog = {
    'o-general-ac': const ProductDetail(
      id: 'o-general-ac',
      name: 'O General 2 Ton Split AC',
      subtitle: 'ASGG24CETA-B Inverter',
      breadcrumbs: ['Home', 'AC', 'Split AC', 'O General'],
      imageColor: Color(0xFFE2E8F0),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=800&q=80',
      galleryImageUrls: [
        'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=400&q=80',
        'https://images.unsplash.com/photo-1585771724684-38269d66362f?w=400&q=80',
        'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=400&q=80',
      ],
      badgeLabel: 'Bestseller',
      mrp: '₹64,990',
      salePrice: '₹47,499',
      discountPercent: 27,
      savingsLabel: 'You save ₹17,491 (27%)',
      rating: 4.7,
      reviewCount: 2184,
      dealDuration: Duration(minutes: 29, seconds: 45),
      seller: _shivSeller,
      fulfillmentOptions: [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹499 delivery charge',
        ),
      ],
    ),
    'iphone-15': ProductDetail(
      id: 'iphone-15',
      name: 'iPhone 15 128GB',
      subtitle: 'A2846 · Blue',
      breadcrumbs: ['Home', 'Mobiles', 'Apple', 'iPhone 15'],
      imageColor: const Color(0xFF334155),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl:
          'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=400&q=80',
        'https://images.unsplash.com/photo-1695048133142-1a20484d2569?w=400&q=80',
        'https://images.unsplash.com/photo-1510557880182-3d4d3cba35a5?w=400&q=80',
      ],
      badgeLabel: 'Bestseller',
      mrp: '₹79,900',
      salePrice: '₹69,999',
      discountPercent: 12,
      savingsLabel: 'You save ₹9,901 (12%)',
      rating: 4.8,
      reviewCount: 124,
      dealDuration: const Duration(minutes: 45),
      seller: _shivSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹99 delivery charge',
        ),
      ],
    ),
    'smartphone-128gb': ProductDetail(
      id: 'smartphone-128gb',
      name: 'Smartphone 128GB',
      subtitle: '6.5" AMOLED Display',
      breadcrumbs: ['Home', 'Mobiles', 'Smartphones'],
      imageColor: const Color(0xFF0F172A),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl:
          'https://images.unsplash.com/photo-1610945415295-d9bbf078e59c?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1610945415295-d9bbf078e59c?w=400&q=80',
        'https://images.unsplash.com/photo-1598327272328-84c6839e2d6e?w=400&q=80',
      ],
      mrp: '₹24,999',
      salePrice: '₹19,999',
      discountPercent: 20,
      savingsLabel: 'You save ₹5,000 (20%)',
      rating: 4.6,
      reviewCount: 89,
      seller: _raviSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹79 delivery charge',
        ),
      ],
    ),
    'running-shoes': ProductDetail(
      id: 'running-shoes',
      name: 'Running Shoes',
      subtitle: 'Men · Size 8-10',
      breadcrumbs: ['Home', 'Fashion', 'Footwear'],
      imageColor: const Color(0xFFDC2626),
      placeholderIcon: LucideIcons.footprints,
      imageUrl:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=400&q=80',
        'https://images.unsplash.com/photo-1606107557195-0e29a4b5b4aa?w=400&q=80',
      ],
      mrp: '₹4,999',
      salePrice: '₹3,499',
      discountPercent: 30,
      savingsLabel: 'You save ₹1,500 (30%)',
      rating: 4.7,
      reviewCount: 56,
      seller: _freshMartSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹49 delivery charge',
        ),
      ],
    ),
    'samsung-tv-43': ProductDetail(
      id: 'samsung-tv-43',
      name: 'Samsung TV 43"',
      subtitle: 'Crystal 4K UHD',
      breadcrumbs: ['Home', 'Electronics', 'TV'],
      imageColor: const Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=400&q=80',
      ],
      mrp: '₹42,999',
      salePrice: '₹32,999',
      discountPercent: 23,
      savingsLabel: 'You save ₹10,000 (23%)',
      rating: 4.5,
      reviewCount: 312,
      seller: _shivSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹299 delivery charge',
        ),
      ],
    ),
    'bluetooth-speaker': ProductDetail(
      id: 'bluetooth-speaker',
      name: 'Bluetooth Speaker',
      subtitle: 'Portable · 12hr battery',
      breadcrumbs: ['Home', 'Electronics', 'Audio'],
      imageColor: const Color(0xFF0F172A),
      placeholderIcon: LucideIcons.volume2,
      imageUrl:
          'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=400&q=80',
      ],
      mrp: '₹3,499',
      salePrice: '₹2,499',
      discountPercent: 29,
      savingsLabel: 'You save ₹1,000 (29%)',
      rating: 4.4,
      reviewCount: 78,
      seller: _raviSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹49 delivery charge',
        ),
      ],
    ),
    'wireless-earbuds': ProductDetail(
      id: 'wireless-earbuds',
      name: 'Wireless Earbuds',
      subtitle: 'ANC · USB-C case',
      breadcrumbs: ['Home', 'Electronics', 'Audio'],
      imageColor: const Color(0xFF475569),
      placeholderIcon: LucideIcons.headphones,
      imageUrl:
          'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=400&q=80',
      ],
      mrp: '₹2,999',
      salePrice: '₹1,999',
      discountPercent: 33,
      savingsLabel: 'You save ₹1,000 (33%)',
      rating: 4.3,
      reviewCount: 145,
      seller: _raviSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹39 delivery charge',
        ),
      ],
    ),
    'featured-item': ProductDetail(
      id: 'featured-item',
      name: 'Featured Item',
      subtitle: 'Limited time offer',
      breadcrumbs: ['Home', 'Deals'],
      imageColor: const Color(0xFF334155),
      placeholderIcon: LucideIcons.package,
      imageUrl:
          'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&q=80',
      ],
      mrp: '₹1,299',
      salePrice: '₹999',
      discountPercent: 23,
      savingsLabel: 'You save ₹300 (23%)',
      rating: 4.5,
      reviewCount: 42,
      seller: _freshMartSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹49 delivery charge',
        ),
      ],
    ),
    'fresh-vegetables-pack': ProductDetail(
      id: 'fresh-vegetables-pack',
      name: 'Fresh Vegetables Pack',
      subtitle: 'Farm fresh · 1 kg mix',
      breadcrumbs: ['Home', 'Grocery', 'Vegetables'],
      imageColor: const Color(0xFF065F46),
      placeholderIcon: LucideIcons.leaf,
      imageUrl:
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400&q=80',
      ],
      mrp: '₹199',
      salePrice: '₹149',
      discountPercent: 25,
      savingsLabel: 'You save ₹50 (25%)',
      rating: 4.6,
      reviewCount: 88,
      seller: _smartBazaarSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹29 delivery charge',
        ),
      ],
    ),
    'daily-essentials': ProductDetail(
      id: 'daily-essentials',
      name: 'Daily Essentials',
      subtitle: 'Household combo pack',
      breadcrumbs: ['Home', 'Grocery', 'Essentials'],
      imageColor: const Color(0xFF7C2D12),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
      ],
      mrp: '₹399',
      salePrice: '₹299',
      discountPercent: 25,
      savingsLabel: 'You save ₹100 (25%)',
      rating: 4.4,
      reviewCount: 64,
      seller: _smartBazaarSeller,
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹39 delivery charge',
        ),
      ],
    ),
  };
}
