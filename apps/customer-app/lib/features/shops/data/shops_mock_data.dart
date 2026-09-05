import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'shops_models.dart';

abstract final class ShopsMockData {
  static const sponsoredShops = [
    ShopItem(
      id: 'smart-bazaar',
      name: 'Smart Bazaar',
      offer: '10% OFF',
      category: 'Grocery',
      rating: 4.5,
      reviewCount: '320',
      distance: '420 m',
      isOpen: true,
      openTill: '10:00 PM',
      isVerified: true,
      locality: 'MP Nagar',
      nazdikwalaId: 'NW-SB-1042',
      completedOrdersCount: 1840,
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
      offer: '15% OFF',
      category: 'Grocery',
      rating: 4.4,
      reviewCount: '210',
      distance: '550 m',
      isOpen: true,
      openTill: '9:30 PM',
      isVerified: true,
      locality: 'New Market',
      nazdikwalaId: 'NW-FM-2108',
      completedOrdersCount: 960,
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
      locality: 'MP Nagar',
      nazdikwalaId: 'NW-SE-3310',
      completedOrdersCount: 2470,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1556742049-0cfed4f6a45d?w=800&q=80',
      supportsDelivery: false,
      phone: '+919876543210',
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
      locality: 'Arera Colony',
      nazdikwalaId: 'NW-MT-1186',
      completedOrdersCount: 410,
      supportsDelivery: false,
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
      locality: 'TT Nagar',
      nazdikwalaId: 'NW-CP-0901',
      completedOrdersCount: 3120,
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
      locality: 'New Market',
      nazdikwalaId: 'NW-PD-4412',
      completedOrdersCount: 5280,
      supportsBooking: true,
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
      locality: 'MP Nagar',
      nazdikwalaId: 'NW-SS-7720',
      completedOrdersCount: 1340,
      supportsDelivery: false,
      supportsBooking: true,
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
      locality: 'DB Mall',
      nazdikwalaId: 'NW-BW-5504',
      completedOrdersCount: 780,
      imageColor: Color(0xFF1D4ED8),
      placeholderIcon: LucideIcons.bookOpen,
      imageUrl:
          'https://images.unsplash.com/photo-1507842217343-583bb7270b66?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1481627834876-b7833e8f5570?w=800&q=80',
    ),
    ShopItem(
      id: 'green-basket',
      name: 'Green Basket',
      category: 'Grocery',
      rating: 4.5,
      reviewCount: '980',
      distance: '480 m',
      offer: '10% OFF on fresh produce',
      isOpen: true,
      openTill: '9:30 PM',
      isVerified: true,
      locality: 'Arera Colony',
      nazdikwalaId: 'NW-GB-2201',
      completedOrdersCount: 2640,
      imageColor: Color(0xFF047857),
      placeholderIcon: LucideIcons.leaf,
      imageUrl:
          'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1578916171728-46686e7418d8?w=800&q=80',
    ),
    ShopItem(
      id: 'cafe-mocha',
      name: 'Cafe Mocha',
      category: 'Cafe',
      rating: 4.3,
      reviewCount: '720',
      distance: '650 m',
      offer: 'Buy 1 Get 1 on beverages',
      isOpen: true,
      openTill: '11:30 PM',
      isVerified: true,
      locality: 'MP Nagar',
      nazdikwalaId: 'NW-CM-3088',
      completedOrdersCount: 1910,
      supportsBooking: true,
      imageColor: Color(0xFF7C2D12),
      placeholderIcon: LucideIcons.cupSoda,
      imageUrl:
          'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800&q=80',
    ),
    ShopItem(
      id: 'kailash-sweets',
      name: 'Kailash Sweets',
      category: 'Sweets',
      rating: 4.7,
      reviewCount: '1.8K',
      distance: '800 m',
      offer: '15% OFF festive packs',
      isOpen: true,
      openTill: '10:00 PM',
      isVerified: true,
      locality: 'New Market',
      nazdikwalaId: 'NW-KS-6144',
      completedOrdersCount: 4210,
      imageColor: Color(0xFFB45309),
      placeholderIcon: LucideIcons.cake,
      imageUrl:
          'https://images.unsplash.com/photo-1606313564200-e75d5e30476c?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=800&q=80',
    ),
    ShopItem(
      id: 'sagar-bakery',
      name: 'Sagar Bakery',
      category: 'Bakery',
      rating: 4.4,
      reviewCount: '610',
      distance: '540 m',
      offer: '20% OFF cakes',
      isOpen: true,
      openTill: '9:00 PM',
      isVerified: true,
      locality: 'TT Nagar',
      nazdikwalaId: 'NW-SBK-0917',
      completedOrdersCount: 1560,
      imageColor: Color(0xFFC2410C),
      placeholderIcon: LucideIcons.cake,
      imageUrl:
          'https://images.unsplash.com/photo-1509440159596-0249088772ff?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1555507036-ab1f4038808a?w=800&q=80',
    ),
    ShopItem(
      id: 'urban-threads',
      name: 'Urban Threads',
      category: 'Fashion',
      rating: 4.2,
      reviewCount: '430',
      distance: '1.1 km',
      offer: 'Flat 25% OFF',
      isOpen: true,
      openTill: '9:30 PM',
      isVerified: true,
      locality: 'DB Mall',
      nazdikwalaId: 'NW-UT-8832',
      completedOrdersCount: 890,
      imageColor: Color(0xFF1E3A5F),
      placeholderIcon: LucideIcons.shirt,
      imageUrl:
          'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=800&q=80',
    ),
    ShopItem(
      id: 'fixit-hardware',
      name: 'Fixit Hardware',
      category: 'Hardware',
      rating: 4.5,
      reviewCount: '390',
      distance: '1.8 km',
      offer: '12% OFF tools',
      isOpen: true,
      openTill: '8:00 PM',
      isVerified: true,
      locality: 'Govindpura',
      nazdikwalaId: 'NW-FH-4470',
      completedOrdersCount: 1120,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.wrench,
      imageUrl:
          'https://images.unsplash.com/photo-1581244277943-fe4a9c777189?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1504148455328-c376907d081c?w=800&q=80',
    ),
    ShopItem(
      id: 'daily-dairy',
      name: 'Daily Dairy',
      category: 'Dairy',
      rating: 4.6,
      reviewCount: '1.1K',
      distance: '350 m',
      offer: '10% OFF on dairy',
      isOpen: true,
      openTill: '8:30 PM',
      isVerified: true,
      locality: 'Arera Colony',
      nazdikwalaId: 'NW-DD-1055',
      completedOrdersCount: 3480,
      imageColor: Color(0xFF0369A1),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1628088062854-d1870b4553da?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1550583724-b2692b85b150?w=800&q=80',
    ),
    ShopItem(
      id: 'petal-house',
      name: 'Petal House',
      category: 'Florist',
      rating: 4.3,
      reviewCount: '280',
      distance: '920 m',
      offer: '15% OFF bouquets',
      isOpen: false,
      opensAt: '9:00 AM',
      openTill: '8:00 PM',
      isVerified: false,
      locality: 'MP Nagar',
      nazdikwalaId: 'NW-PH-2290',
      completedOrdersCount: 640,
      imageColor: Color(0xFFBE185D),
      placeholderIcon: LucideIcons.sparkles,
      imageUrl:
          'https://images.unsplash.com/photo-1487530811176-3780de880c2d?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1490750967868-88aa6486a31d?w=800&q=80',
    ),
    ShopItem(
      id: 'optic-care',
      name: 'Optic Care',
      category: 'Optical',
      rating: 4.4,
      reviewCount: '350',
      distance: '1.4 km',
      offer: 'Flat ₹500 OFF frames',
      isOpen: true,
      openTill: '8:30 PM',
      isVerified: true,
      locality: 'New Market',
      nazdikwalaId: 'NW-OC-6712',
      completedOrdersCount: 720,
      supportsDelivery: false,
      supportsBooking: true,
      imageColor: Color(0xFF0F766E),
      placeholderIcon: LucideIcons.store,
      imageUrl:
          'https://images.unsplash.com/photo-1574258495973-f31d45dbace4?w=400&q=80',
      coverImageUrl:
          'https://images.unsplash.com/photo-1511499767150-a48a237f0083?w=800&q=80',
    ),
  ];

  static List<ShopItem> get allShopItems => [
    ...sponsoredShops,
    ...topRatedShops,
    ...allShops,
  ];

  static ShopItem? shopById(String id) {
    for (final shop in allShopItems) {
      if (shop.id == id || shop.nazdikwalaId == id) return shop;
    }
    return null;
  }

  static int deliveryFeeMinorFor(String shopId) {
    return switch (shopId) {
      'punjabi-dhaba' => 2900,
      'city-pharmacy' => 1900,
      'smart-bazaar' => 2900,
      'fresh-mart' => 2900,
      _ => 2900,
    };
  }

  static List<ShopItem> similarTo(String id, {int limit = 4}) {
    return allShopItems.where((shop) => shop.id != id).take(limit).toList();
  }

  static ShopDetail detailFor(String id) {
    final shop = shopById(id);
    if (shop == null) {
      throw ArgumentError('Unknown shop id: $id');
    }
    return _details[shop.id] ?? _defaultDetail(shop);
  }

  static const _defaultReviews = [
    ShopReviewPreview(
      initials: 'R',
      rating: 4.8,
      backgroundColor: Color(0xFF3F4195),
    ),
    ShopReviewPreview(
      initials: 'A',
      rating: 5.0,
      backgroundColor: Color(0xFF16A34A),
    ),
    ShopReviewPreview(
      initials: 'S',
      rating: 4.2,
      backgroundColor: Color(0xFFD97706),
    ),
    ShopReviewPreview(
      initials: 'K',
      rating: 3.8,
      backgroundColor: Color(0xFFDB2777),
    ),
    ShopReviewPreview(
      initials: 'M',
      rating: 1.0,
      backgroundColor: Color(0xFFDC2626),
    ),
  ];

  static ShopDetail _defaultDetail(ShopItem shop) {
    return ShopDetail(
      shop: shop,
      about:
          '${shop.name} is a trusted local business serving customers in your area. Check live hours, fulfilment options, and the catalogue before you visit or order.',
      reviewHighlight:
          'Neighbours mention reliable service, fair prices, and a convenient location in ${shop.locality ?? 'your area'}.',
      catalogueCount: 24,
      offers: _offersFor(shop),
      reviews: _defaultReviews,
      highlights: const [
        ShopHighlight(
          label: 'Store',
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
          label: 'Interior',
          imageColor: Color(0xFF7C3AED),
          imageUrl:
              'https://images.unsplash.com/photo-1441986300917-64674bd600d8?w=200&q=80',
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
              'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'iphone-15',
          name: 'iPhone 15',
          price: '₹69,999',
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.smartphone,
          imageUrl: 'assets/images/home/product_iphone.jpg',
        ),
        ShopProductPreview(
          id: 'samsung-tv-43',
          name: 'Samsung TV 43"',
          price: '₹32,999',
          imageColor: Color(0xFF1E293B),
          placeholderIcon: LucideIcons.tv,
          imageUrl:
              'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'bluetooth-speaker',
          name: 'Bluetooth Speaker',
          price: '₹2,499',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.volume2,
          imageUrl:
              'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'wireless-earbuds',
          name: 'Wireless Earbuds',
          price: '₹1,999',
          imageColor: Color(0xFF475569),
          placeholderIcon: LucideIcons.headphones,
          imageUrl:
              'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'smartphone-128gb',
          name: 'Smartphone 128GB',
          price: '₹19,999',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.smartphone,
          imageUrl: 'assets/images/home/product_phone.jpg',
        ),
      ],
    );
  }

  static List<ShopOffer> _offersFor(ShopItem shop) {
    final offers = <ShopOffer>[];
    if (shop.offer != null) {
      offers.add(
        ShopOffer(
          title: shop.offer!,
          subtitle: 'Vendor-funded offer on eligible items',
        ),
      );
    }
    offers.add(
      const ShopOffer(
        title: 'Pickup at shop',
        subtitle: 'Reserve and collect when you visit',
      ),
    );
    if (shop.supportsDelivery) {
      offers.add(
        const ShopOffer(
          title: 'Local delivery',
          subtitle: 'Delivered by the shop',
        ),
      );
    }
    return offers.take(2).toList();
  }

  static final Map<String, ShopDetail> _details = {
    'shiv-electronics': ShopDetail(
      shop: topRatedShops[0],
      about:
          'Shiv Electronics is your trusted neighbourhood store for mobiles, TVs, appliances and accessories. Genuine products with warranty support, and staff who can help you compare models before you buy.',
      reviewHighlight:
          'Customers like the warranty help, genuine stock, and quick billing. A few reviews mention waiting during peak evening hours.',
      catalogueCount: 86,
      offers: const [
        ShopOffer(
          title: 'Exchange extra ₹2,000',
          subtitle: 'On selected mobiles and TVs this week',
        ),
        ShopOffer(
          title: 'Pickup at shop',
          subtitle: 'Reserve now and collect from MP Nagar',
        ),
      ],
      reviews: _defaultReviews,
      highlights: const [
        ShopHighlight(
          label: 'Store',
          imageColor: Color(0xFF334155),
          imageUrl:
              'https://images.unsplash.com/photo-1556742049-0cfed4f6a45d?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Mobiles',
          imageColor: Color(0xFF1E293B),
          imageUrl:
              'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=400&q=80',
        ),
        ShopHighlight(
          label: 'TVs',
          imageColor: Color(0xFF0F172A),
          imageUrl:
              'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Offers',
          imageColor: Color(0xFFF97316),
          imageUrl:
              'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?w=400&q=80',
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
              'https://images.unsplash.com/photo-1585771724684-38269d66362f?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'iphone-15',
          name: 'iPhone 15',
          price: '₹69,999',
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.smartphone,
          imageUrl: 'assets/images/home/product_iphone.jpg',
        ),
        ShopProductPreview(
          id: 'samsung-tv-43',
          name: 'Samsung TV 43"',
          price: '₹32,999',
          imageColor: Color(0xFF1E293B),
          placeholderIcon: LucideIcons.tv,
          imageUrl:
              'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'bluetooth-speaker',
          name: 'Bluetooth Speaker',
          price: '₹2,499',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.volume2,
          imageUrl:
              'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'wireless-earbuds',
          name: 'Wireless Earbuds',
          price: '₹1,999',
          imageColor: Color(0xFF475569),
          placeholderIcon: LucideIcons.headphones,
          imageUrl:
              'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'smartphone-128gb',
          name: 'Smartphone 128GB',
          price: '₹19,999',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.smartphone,
          imageUrl: 'assets/images/home/product_phone.jpg',
        ),
        ShopProductPreview(
          id: 'whirlpool-washer',
          name: 'Whirlpool 7kg Washer',
          price: '₹16,499',
          imageColor: Color(0xFF1E3A5F),
          placeholderIcon: LucideIcons.washingMachine,
          imageUrl:
              'https://images.unsplash.com/photo-1626806787461-102c1bfaaea1?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'samsung-fridge',
          name: 'Samsung 253L Fridge',
          price: '₹24,990',
          imageColor: Color(0xFF334155),
          placeholderIcon: LucideIcons.refrigerator,
          imageUrl:
              'https://images.unsplash.com/photo-1571175443880-49e1d25b2bc5?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'hp-15s-laptop',
          name: 'HP 15s Laptop',
          price: '₹42,999',
          imageColor: Color(0xFF0F172A),
          placeholderIcon: LucideIcons.laptop,
          imageUrl:
              'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=600&q=80',
        ),
        ShopProductPreview(
          id: 'mi-power-bank',
          name: 'Mi 20000mAh Power Bank',
          price: '₹1,299',
          imageColor: Color(0xFF475569),
          placeholderIcon: LucideIcons.batteryCharging,
          imageUrl:
              'https://images.unsplash.com/photo-1609091839311-d5369f90ff51?w=600&q=80',
        ),
      ],
    ),
    'smart-bazaar': ShopDetail(
      shop: sponsoredShops[0],
      about:
          'Smart Bazaar offers everyday groceries, snacks and household essentials with fast local delivery. Stock is updated through the store catalogue so you can pickup or get it delivered nearby.',
      reviewHighlight:
          'Shoppers praise fresh stock and same-day delivery. A few notes mention peak-hour crowding at the billing counter.',
      catalogueCount: 240,
      offers: const [
        ShopOffer(
          title: '10% OFF',
          subtitle: 'On orders above ₹299 from this store',
        ),
        ShopOffer(
          title: 'Pickup in 20 min',
          subtitle: 'Reserve items and collect from MP Nagar',
        ),
      ],
      reviews: _defaultReviews,
      highlights: const [
        ShopHighlight(
          label: 'Aisles',
          imageColor: Color(0xFF7C2D12),
          imageUrl:
              'https://images.unsplash.com/photo-1542838132-92c53300491e?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Produce',
          imageColor: Color(0xFF16A34A),
          imageUrl:
              'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Offers',
          imageColor: Color(0xFFF97316),
          imageUrl:
              'https://images.unsplash.com/photo-1607082348824-0a96f2a4b9da?w=400&q=80',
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
    'punjabi-dhaba': ShopDetail(
      shop: allShops[0],
      about:
          'Punjabi Dhaba has been serving North Indian favourites in New Market since 2019. Visit for dine-in and table booking, or order delivery from the menu. Taxes and service charges are shown before you pay.',
      reviewHighlight:
          'Guests highlight generous portions, dal makhani, and a lively dining room. A few reviews mention weekend waiting time.',
      catalogueCount: 48,
      offers: const [
        ShopOffer(
          title: '15% OFF up to ₹100',
          subtitle: 'Vendor-funded offer on eligible dishes',
        ),
        ShopOffer(
          title: 'Table booking',
          subtitle: 'Reserve a table before you visit',
        ),
      ],
      reviews: _defaultReviews,
      highlights: const [
        ShopHighlight(
          label: 'Dining',
          imageColor: Color(0xFFB45309),
          imageUrl:
              'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Thali',
          imageColor: Color(0xFF9A3412),
          imageUrl:
              'https://images.unsplash.com/photo-1585937421612-70a008356fbe?w=400&q=80',
        ),
        ShopHighlight(
          label: 'Kitchen',
          imageColor: Color(0xFF7C2D12),
          imageUrl:
              'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&q=80',
        ),
      ],
      products: const [
        ShopProductPreview(
          id: 'butter-chicken',
          name: 'Butter Chicken',
          price: '₹320',
          imageColor: Color(0xFFB45309),
          placeholderIcon: LucideIcons.utensils,
          imageUrl:
              'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'dal-makhani',
          name: 'Dal Makhani',
          price: '₹220',
          imageColor: Color(0xFF7C2D12),
          placeholderIcon: LucideIcons.utensils,
          imageUrl:
              'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'paneer-tikka',
          name: 'Paneer Tikka',
          price: '₹260',
          imageColor: Color(0xFFEA580C),
          placeholderIcon: LucideIcons.utensils,
          imageUrl:
              'https://images.unsplash.com/photo-1567188040759-fb8a883dc6d8?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'garlic-naan',
          name: 'Garlic Naan',
          price: '₹40',
          imageColor: Color(0xFFD97706),
          placeholderIcon: LucideIcons.utensils,
          imageUrl:
              'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'chicken-biryani',
          name: 'Chicken Biryani',
          price: '₹280',
          imageColor: Color(0xFF9A3412),
          placeholderIcon: LucideIcons.utensils,
          imageUrl:
              'https://images.unsplash.com/photo-1589302168068-964664d93dc0?w=400&q=80',
        ),
        ShopProductPreview(
          id: 'mango-lassi',
          name: 'Mango Lassi',
          price: '₹90',
          imageColor: Color(0xFFF59E0B),
          placeholderIcon: LucideIcons.cupSoda,
          imageUrl:
              'https://images.unsplash.com/photo-1527661591475-527312dd65f5?w=400&q=80',
        ),
      ],
    ),
  };
}
