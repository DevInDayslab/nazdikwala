import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'shops_models.dart';

abstract final class ShopsMockData {
  static const sponsoredShops = [
    ShopItem(
      id: 'smart-bazaar',
      name: 'Smart Bazaar',
      offer: '10% OFF · Free Delivery',
      category: 'Grocery',
      rating: 4.5,
      reviewCount: '320',
      distance: '420 m',
      isOpen: true,
      openTill: '10:00 PM',
      isVerified: true,
      imageColor: Color(0xFF7C2D12),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=500&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1607083206869-4c7672e72a8a?w=800&q=80',
      isSponsored: true,
    ),
    ShopItem(
      id: 'fresh-mart',
      name: 'Fresh Mart',
      offer: '15% OFF · Same Day',
      category: 'Grocery',
      rating: 4.4,
      reviewCount: '210',
      distance: '550 m',
      isOpen: true,
      openTill: '9:30 PM',
      isVerified: true,
      imageColor: Color(0xFF065F46),
      placeholderIcon: LucideIcons.store,
      imageUrl:
          'https://images.unsplash.com/photo-1578916171728-46686e7418d8?w=500&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1542838132-92c53300491e?w=800&q=80',
      isSponsored: true,
    ),
  ];

  static const topRatedShops = [
    ShopItem(
      id: 'shiv-electronics',
      name: 'Shiv Electronics',
      category: 'Electronics',
      rating: 4.6,
      reviewCount: '512',
      distance: '350 m',
      isOpen: true,
      openTill: '10:30 PM',
      isVerified: true,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1556742049-0cfed4f6a45d?w=800&q=80',
    ),
    ShopItem(
      id: 'maa-tailors',
      name: 'Maa Tailors',
      category: 'Tailoring',
      rating: 4.6,
      reviewCount: '186',
      distance: '250 m',
      isOpen: true,
      openTill: '8:00 PM',
      isVerified: true,
      imageColor: Color(0xFF7C3AED),
      placeholderIcon: LucideIcons.scissors,
      imageUrl:
          'https://images.unsplash.com/photo-1558171813-4c088753af8f?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1617038220319-276d3aa0b0d0?w=800&q=80',
    ),
    ShopItem(
      id: 'city-pharmacy',
      name: 'City Pharmacy',
      category: 'Pharmacy',
      rating: 4.5,
      reviewCount: '340',
      distance: '320 m',
      isOpen: true,
      openTill: '11:00 PM',
      isVerified: true,
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.pill,
      imageUrl:
          'https://images.unsplash.com/photo-1587854692152-cf660aba24e3?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1576602976047-174e05a5c057?w=800&q=80',
    ),
  ];

  static const allShops = [
    ShopItem(
      id: 'punjabi-dhaba',
      name: 'Punjabi Dhaba',
      category: 'Restaurant',
      rating: 4.5,
      reviewCount: '1.2K',
      distance: '1.2 km',
      offer: '15% OFF up to ₹100',
      isOpen: true,
      openTill: '11:00 PM',
      isVerified: true,
      imageColor: Color(0xFFB45309),
      placeholderIcon: LucideIcons.utensils,
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800&q=80',
    ),
    ShopItem(
      id: 'style-studio',
      name: 'Style Studio',
      category: 'Salon',
      rating: 4.6,
      reviewCount: '860',
      distance: '900 m',
      offer: 'Flat 20% OFF',
      isOpen: true,
      openTill: '9:00 PM',
      isVerified: true,
      imageColor: Color(0xFFDB2777),
      placeholderIcon: LucideIcons.sparkles,
      imageUrl:
          'https://images.unsplash.com/photo-1560066984-138dadb4c035?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?w=800&q=80',
    ),
    ShopItem(
      id: 'book-world',
      name: 'Book World',
      category: 'Books',
      rating: 4.4,
      reviewCount: '540',
      distance: '1.5 km',
      offer: 'Buy 2 Get 1 Free',
      isOpen: true,
      openTill: '8:30 PM',
      isVerified: false,
      imageColor: Color(0xFF1D4ED8),
      placeholderIcon: LucideIcons.bookOpen,
      imageUrl:
          'https://images.unsplash.com/photo-1507842217343-583bb7270b66?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=800&q=80',
    ),
  ];

  static List<ShopItem> get allShopItems => [
        ...sponsoredShops,
        ...topRatedShops,
        ...allShops,
      ];

  static ShopItem? shopById(String id) {
    for (final shop in allShopItems) {
      if (shop.id == id) return shop;
    }
    return null;
  }

  static ShopDetail detailFor(String id) {
    final shop = shopById(id);
    if (shop == null) {
      throw ArgumentError('Unknown shop id: $id');
    }
    return _details[id] ?? _defaultDetail(shop);
  }

  static ShopDetail _defaultDetail(ShopItem shop) {
    return ShopDetail(
      shop: shop,
      about:
          '${shop.name} is a trusted local business serving customers in your area.',
      highlights: const [
        ShopHighlight(
          label: 'New Arrivals',
          imageColor: Color(0xFF334155),
          imageUrl:
              'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Offers',
          imageColor: Color(0xFFF97316),
          imageUrl:
              'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Reels',
          imageColor: Color(0xFF7C3AED),
          imageUrl:
              'https://images.unsplash.com/photo-1611162616475-46b635cb6848?w=200&q=80',
        ),
      ],
      products: const [
        ShopProductPreview(
          id: 'featured-item',
          name: 'Featured Item',
          price: '₹999',
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.package,
          imageUrl:
              'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400&q=80',
        ),
      ],
    );
  }

  static final Map<String, ShopDetail> _details = {
    'shiv-electronics': ShopDetail(
      shop: topRatedShops[0],
      about:
          'Shiv Electronics is your trusted neighbourhood store for mobiles, TVs, appliances and accessories. Genuine products with warranty support.',
      highlights: const [
        ShopHighlight(
          label: 'New Arrivals',
          imageColor: Color(0xFF334155),
          imageUrl:
              'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Offers',
          imageColor: Color(0xFFF97316),
          imageUrl:
              'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Reels',
          imageColor: Color(0xFF7C3AED),
          imageUrl:
              'https://images.unsplash.com/photo-1611162616475-46b635cb6848?w=200&q=80',
        ),
      ],
      products: const [
        ShopProductPreview(
          id: 'o-general-ac',
          name: 'O General 2 Ton Split AC',
          price: '₹47,499',
          imageColor: Color(0xFFE2E8F0),
          placeholderIcon: LucideIcons.airVent,
          imageUrl:
              'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'iphone-15',
          name: 'iPhone 15',
          price: '₹69,999',
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.smartphone,
          imageUrl:
              'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'samsung-tv-43',
          name: 'Samsung TV 43"',
          price: '₹32,999',
          imageColor: Color(0xFF1E293B),
          placeholderIcon: LucideIcons.tv,
          imageUrl:
              'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'bluetooth-speaker',
          name: 'Bluetooth Speaker',
          price: '₹2,499',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.volume2,
          imageUrl:
              'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'wireless-earbuds',
          name: 'Wireless Earbuds',
          price: '₹1,999',
          imageColor: Color(0xFF475569),
          placeholderIcon: LucideIcons.headphones,
          imageUrl:
              'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=400&q=80',
        ),
      ],
    ),
    'smart-bazaar': ShopDetail(
      shop: sponsoredShops[0],
      about:
          'Smart Bazaar offers everyday groceries, snacks and household essentials with fast local delivery.',
      highlights: const [
        ShopHighlight(
          label: 'New Arrivals',
          imageColor: Color(0xFF7C2D12),
          imageUrl:
              'https://images.unsplash.com/photo-1542838132-92c53300491e?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Offers',
          imageColor: Color(0xFF16A34A),
          imageUrl:
              'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?w=200&q=80',
        ),
        ShopHighlight(
          label: 'Reels',
          imageColor: Color(0xFF7C3AED),
          imageUrl:
              'https://images.unsplash.com/photo-1611162616475-46b635cb6848?w=200&q=80',
        ),
      ],
      products: const [
        ShopProductPreview(
          id: 'fresh-vegetables-pack',
          name: 'Fresh Vegetables Pack',
          price: '₹149',
          imageColor: Color(0xFF065F46),
          placeholderIcon: LucideIcons.leaf,
          imageUrl:
              'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'daily-essentials',
          name: 'Daily Essentials',
          price: '₹299',
          imageColor: Color(0xFF7C2D12),
          placeholderIcon: LucideIcons.shoppingBasket,
          imageUrl:
              'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
        ),
      ],
    ),
  };
}
