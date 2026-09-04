import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'product_models.dart';

const _pickup = ProductFulfillmentOption(
  type: ProductFulfillmentType.pickup,
  title: 'Pickup by Self',
  subtitle: 'No delivery charges',
);

abstract final class ProductsMockData {
  static ProductDetail detailFor(String id) {
    final product = _catalog[id];
    if (product == null) {
      throw ArgumentError('Unknown product id: $id');
    }
    return product;
  }

  static ProductDetail? tryDetailFor(String id) => _catalog[id];

  static Iterable<ProductDetail> get all => _catalog.values;

  static List<ProductDetail> forShop(String shopId) {
    return _catalog.values
        .where((product) => product.seller.shopId == shopId)
        .toList();
  }

  static List<ProductDetail> similarTo(String id) {
    final product = tryDetailFor(id);
    if (product == null) return const [];
    return forShop(
      product.seller.shopId,
    ).where((item) => item.id != id).toList();
  }

  static List<ProductDetail> youMightAlsoLike(String id, {int limit = 8}) {
    final product = tryDetailFor(id);
    final others = all.where((item) => item.id != id);
    if (product == null) return others.take(limit).toList();

    final fromOtherShops = others
        .where((item) => item.seller.shopId != product.seller.shopId)
        .toList();
    if (fromOtherShops.length >= limit) {
      return fromOtherShops.take(limit).toList();
    }

    final sameShop = others
        .where((item) => item.seller.shopId == product.seller.shopId)
        .toList();
    return [...fromOtherShops, ...sameShop].take(limit).toList();
  }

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

  static List<ProductSpec> _specs({
    required String brand,
    required String type,
    String? model,
    String? colour,
    String warranty = '1 year manufacturer warranty',
    String origin = 'India',
  }) {
    return [
      ProductSpec(label: 'Brand', value: brand),
      ProductSpec(label: 'Product Type', value: type),
      if (model != null) ProductSpec(label: 'Model', value: model),
      if (colour != null) ProductSpec(label: 'Colour', value: colour),
      ProductSpec(label: 'Warranty', value: warranty),
      ProductSpec(label: 'Country of Origin', value: origin),
    ];
  }

  static const _electronicsReturn = '7-day replacement';
  static const _groceryReturn = 'No return or replacement';

  static final Map<String, ProductDetail> _catalog = {
    'o-general-ac': ProductDetail(
      id: 'o-general-ac',
      name: 'O General 2 Ton Split AC',
      subtitle: 'ASGG24CETA-B Inverter',
      breadcrumbs: const ['Home', 'AC', 'Split AC', 'O General'],
      imageColor: const Color(0xFFE2E8F0),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1585771724684-38269d66362f?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1585771724684-38269d66362f?w=400&q=80',
        'https://images.unsplash.com/photo-1585771724684-38269d66362f?w=400&q=80',
        'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=400&q=80',
      ],
      badgeLabel: 'Bestseller',
      mrp: '₹64,990',
      salePrice: '₹47,499',
      discountPercent: 27,
      savingsLabel: '₹17,491 OFF',
      rating: 4.7,
      reviewCount: 2184,
      dealDuration: const Duration(minutes: 29, seconds: 45),
      seller: _shivSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'O General',
        type: 'Split AC',
        model: 'ASGG24CETA-B',
        warranty: '1 year on product, 10 years on compressor',
      ),
      information:
          'Inverter split AC with copper condenser. Installation available at the shop. Pickup from Shiv Electronics or opt for seller delivery.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Mobiles', 'Apple', 'iPhone 15'],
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
      savingsLabel: '₹9,901 OFF',
      rating: 4.8,
      reviewCount: 124,
      dealDuration: const Duration(minutes: 45),
      seller: _shivSeller,
      quantityLabel: '1 unit (128 GB)',
      highlights: _specs(
        brand: 'Apple',
        type: 'Smartphone',
        model: 'iPhone 15',
        colour: 'Blue',
        warranty: '1 year manufacturer warranty',
      ),
      information:
          'iPhone 15 128GB Blue, billed from Shiv Electronics. Check the box and IMEI at pickup. Seller delivery available in the city.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹99 delivery charge',
        ),
      ],
      priceHistory: [
        ProductPriceHistoryPoint(
          priceMinor: 7499900,
          mrpMinor: 7990000,
          effectiveFrom: DateTime(2026, 6, 1),
        ),
        ProductPriceHistoryPoint(
          priceMinor: 6999900,
          mrpMinor: 7990000,
          effectiveFrom: DateTime(2026, 8, 1),
        ),
      ],
    ),
    'smartphone-128gb': ProductDetail(
      id: 'smartphone-128gb',
      name: 'Smartphone 128GB',
      subtitle: '6.5" AMOLED Display',
      breadcrumbs: const ['Home', 'Mobiles', 'Smartphones'],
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
      savingsLabel: '₹5,000 OFF',
      rating: 4.6,
      reviewCount: 89,
      seller: _raviSeller,
      quantityLabel: '1 unit (128 GB)',
      highlights: _specs(
        brand: 'Generic',
        type: 'Smartphone',
        model: '6.5" AMOLED',
      ),
      information:
          '128GB smartphone with AMOLED display. Sold by Ravi Electronics with pickup and local delivery.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Fashion', 'Footwear'],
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
      savingsLabel: '₹1,500 OFF',
      rating: 4.7,
      reviewCount: 56,
      seller: _freshMartSeller,
      quantityLabel: '1 pair (Size 8-10)',
      highlights: _specs(
        brand: 'Sprint',
        type: 'Running shoes',
        colour: 'Red / Black',
        warranty: '6 months against manufacturing defects',
      ),
      information:
          'Men’s running shoes in sizes 8–10. Try the fit at Fresh Mart or get them delivered nearby.',
      returnPolicyLabel: '7-day replacement',
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Electronics', 'TV'],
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
      savingsLabel: '₹10,000 OFF',
      rating: 4.5,
      reviewCount: 312,
      seller: _shivSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'Samsung',
        type: 'LED TV',
        model: '43" Crystal 4K UHD',
      ),
      information:
          '43-inch Crystal 4K Samsung TV. Pickup from Shiv Electronics; paid seller delivery for large appliances.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Electronics', 'Audio'],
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
      savingsLabel: '₹1,000 OFF',
      rating: 4.4,
      reviewCount: 78,
      seller: _raviSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'BoomBox',
        type: 'Bluetooth speaker',
        warranty: '1 year manufacturer warranty',
      ),
      information:
          'Portable Bluetooth speaker with up to 12 hours of battery. Available at Ravi Electronics.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Electronics', 'Audio'],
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
      savingsLabel: '₹1,000 OFF',
      rating: 4.3,
      reviewCount: 145,
      seller: _raviSeller,
      quantityLabel: '1 pair',
      highlights: _specs(
        brand: 'SoundPeak',
        type: 'True wireless earbuds',
        colour: 'Black',
      ),
      information:
          'ANC wireless earbuds with USB-C charging case. Pickup or local delivery from Ravi Electronics.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Deals'],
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
      savingsLabel: '₹300 OFF',
      rating: 4.5,
      reviewCount: 42,
      seller: _freshMartSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'Nazdikwala Picks',
        type: 'Featured deal',
        warranty: 'Seller warranty as billed',
      ),
      information:
          'Limited-time featured deal at Fresh Mart. Stock changes quickly — pickup is the fastest option.',
      returnPolicyLabel: '7-day replacement',
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Grocery', 'Vegetables'],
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
      savingsLabel: '₹50 OFF',
      rating: 4.6,
      reviewCount: 88,
      seller: _smartBazaarSeller,
      quantityLabel: '1 pack (1 kg)',
      highlights: const [
        ProductSpec(label: 'Brand', value: 'Smart Bazaar'),
        ProductSpec(label: 'Product Type', value: 'Fresh vegetables'),
        ProductSpec(label: 'Net quantity', value: '1 kg mix'),
        ProductSpec(label: 'Storage', value: 'Keep refrigerated'),
        ProductSpec(label: 'Country of Origin', value: 'India'),
      ],
      information:
          'Farm-fresh mixed vegetables packed at Smart Bazaar. Best picked up the same day. Perishable — no returns.',
      returnPolicyLabel: _groceryReturn,
      fulfillmentOptions: const [
        _pickup,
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
      breadcrumbs: const ['Home', 'Grocery', 'Essentials'],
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
      savingsLabel: '₹100 OFF',
      rating: 4.4,
      reviewCount: 64,
      seller: _smartBazaarSeller,
      quantityLabel: '1 combo pack',
      highlights: const [
        ProductSpec(label: 'Brand', value: 'Smart Bazaar'),
        ProductSpec(label: 'Product Type', value: 'Household combo'),
        ProductSpec(label: 'Pack includes', value: 'Daily grocery staples'),
        ProductSpec(label: 'Country of Origin', value: 'India'),
      ],
      information:
          'Household combo of everyday grocery staples from Smart Bazaar. Packed in-store.',
      returnPolicyLabel: _groceryReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹39 delivery charge',
        ),
      ],
    ),
    'whirlpool-washer': ProductDetail(
      id: 'whirlpool-washer',
      name: 'Whirlpool 7kg Washer',
      subtitle: 'Fully Automatic · Top Load',
      breadcrumbs: const ['Home', 'Appliances', 'Washing Machine'],
      imageColor: const Color(0xFF1E3A5F),
      placeholderIcon: LucideIcons.washingMachine,
      imageUrl:
          'https://images.unsplash.com/photo-1626806787461-102c1bfaaea1?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1626806787461-102c1bfaaea1?w=400&q=80',
      ],
      mrp: '₹21,990',
      salePrice: '₹16,499',
      discountPercent: 25,
      savingsLabel: '₹5,491 OFF',
      rating: 4.5,
      reviewCount: 96,
      seller: _shivSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'Whirlpool',
        type: 'Washing machine',
        model: '7kg Fully Automatic Top Load',
        warranty: '2 years on product, 10 years on motor',
      ),
      information:
          '7kg fully automatic top-load washer. Large-appliance delivery from Shiv Electronics on request.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹299 delivery charge',
        ),
      ],
    ),
    'samsung-fridge': ProductDetail(
      id: 'samsung-fridge',
      name: 'Samsung 253L Fridge',
      subtitle: 'Double Door · Digital Inverter',
      breadcrumbs: const ['Home', 'Appliances', 'Refrigerator'],
      imageColor: const Color(0xFF334155),
      placeholderIcon: LucideIcons.refrigerator,
      imageUrl:
          'https://images.unsplash.com/photo-1571175443880-49e1d25b2bc5?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1571175443880-49e1d25b2bc5?w=400&q=80',
      ],
      mrp: '₹32,990',
      salePrice: '₹24,990',
      discountPercent: 24,
      savingsLabel: '₹8,000 OFF',
      rating: 4.6,
      reviewCount: 142,
      seller: _shivSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'Samsung',
        type: 'Refrigerator',
        model: '253L Double Door Digital Inverter',
      ),
      information:
          '253L double-door Samsung refrigerator. Confirm door orientation at Shiv Electronics before delivery.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹399 delivery charge',
        ),
      ],
    ),
    'hp-15s-laptop': ProductDetail(
      id: 'hp-15s-laptop',
      name: 'HP 15s Laptop',
      subtitle: 'i5 · 16GB · 512GB SSD',
      breadcrumbs: const ['Home', 'Electronics', 'Laptops'],
      imageColor: const Color(0xFF0F172A),
      placeholderIcon: LucideIcons.laptop,
      imageUrl:
          'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=400&q=80',
      ],
      mrp: '₹52,999',
      salePrice: '₹42,999',
      discountPercent: 19,
      savingsLabel: '₹10,000 OFF',
      rating: 4.4,
      reviewCount: 87,
      seller: _shivSeller,
      quantityLabel: '1 unit',
      highlights: _specs(
        brand: 'HP',
        type: 'Laptop',
        model: '15s i5 / 16GB / 512GB SSD',
      ),
      information:
          'HP 15s with Intel i5, 16GB RAM and 512GB SSD. Windows setup can be done at the shop during pickup.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹199 delivery charge',
        ),
      ],
    ),
    'mi-power-bank': ProductDetail(
      id: 'mi-power-bank',
      name: 'Mi 20000mAh Power Bank',
      subtitle: '18W Fast Charging · Dual USB',
      breadcrumbs: const ['Home', 'Electronics', 'Accessories'],
      imageColor: const Color(0xFF475569),
      placeholderIcon: LucideIcons.batteryCharging,
      imageUrl:
          'https://images.unsplash.com/photo-1609091839311-d5369f90ff51?w=800&q=80',
      galleryImageUrls: const [
        'https://images.unsplash.com/photo-1609091839311-d5369f90ff51?w=400&q=80',
      ],
      mrp: '₹1,999',
      salePrice: '₹1,299',
      discountPercent: 35,
      savingsLabel: '₹700 OFF',
      rating: 4.5,
      reviewCount: 210,
      seller: _shivSeller,
      quantityLabel: '1 unit (20000 mAh)',
      highlights: _specs(
        brand: 'Mi',
        type: 'Power bank',
        model: '20000mAh 18W Dual USB',
      ),
      information:
          '20000mAh Mi power bank with 18W fast charging. Compact accessory — easy pickup from Shiv Electronics.',
      returnPolicyLabel: _electronicsReturn,
      fulfillmentOptions: const [
        _pickup,
        ProductFulfillmentOption(
          type: ProductFulfillmentType.delivery,
          title: 'Delivery by Seller',
          subtitle: '₹39 delivery charge',
        ),
      ],
    ),
  };
}
