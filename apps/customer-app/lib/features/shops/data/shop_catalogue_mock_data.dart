import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../products/data/product_models.dart';
import '../../products/data/products_mock_data.dart';
import 'shop_catalogue_models.dart';
import 'shops_mock_data.dart';
import 'shops_models.dart';

abstract final class ShopCatalogueMockData {
  static ShopCatalogue forShop(String shopId) {
    final detail = ShopsMockData.detailFor(shopId);
    final shop = detail.shop;
    final extras = _extrasFor(shop);
    final merged = _mergeProducts(shop, detail.products, extras);
    final categories = _categoriesFrom(shop, merged);
    final groceryOrFood = shop.category == 'Grocery' || shop.isRestaurant;

    return ShopCatalogue(
      shop: shop,
      categories: categories,
      products: merged,
      freeDeliveryMin: groceryOrFood ? 149 : 299,
      showVegFilter: groceryOrFood,
    );
  }

  static List<ShopCatalogueProduct> _mergeProducts(
    ShopItem shop,
    List<ShopProductPreview> previews,
    List<ShopCatalogueProduct> extras,
  ) {
    final byId = <String, ShopCatalogueProduct>{};

    for (final product in ProductsMockData.forShop(shop.id)) {
      byId[product.id] = _fromDetail(product, shop);
    }

    for (final preview in previews) {
      byId.putIfAbsent(preview.id, () {
        final detail = ProductsMockData.tryDetailFor(preview.id);
        if (detail != null) return _fromDetail(detail, shop);
        return _fromPreview(preview, shop);
      });
    }

    for (final extra in extras) {
      byId.putIfAbsent(extra.id, () => extra);
    }

    return byId.values.toList();
  }

  static ShopCatalogueProduct _fromDetail(
    ProductDetail product,
    ShopItem shop,
  ) {
    final categoryLabel = _categoryLabelFrom(product.breadcrumbs, shop);
    return ShopCatalogueProduct(
      id: product.id,
      name: product.name,
      categoryId: _slug(categoryLabel),
      categoryLabel: categoryLabel,
      salePrice: product.salePrice,
      mrp: product.mrp,
      discountPercent: product.discountPercent,
      imageColor: product.imageColor,
      placeholderIcon: product.placeholderIcon,
      quantityLabel: product.subtitle,
      imageUrl: product.imageUrl,
      rating: product.rating,
      reviewCountLabel: _formatReviews(product.reviewCount),
      etaLabel: _etaFor(shop),
      promoLabel: _promoFor(product.discountPercent),
      galleryCount: product.galleryImageUrls.length,
      isVeg: _vegFor(shop, product.id, product.name),
      isAd: product.badgeLabel != null,
    );
  }

  static ShopCatalogueProduct _fromPreview(
    ShopProductPreview preview,
    ShopItem shop,
  ) {
    final categoryLabel = shop.category ?? 'Products';
    return ShopCatalogueProduct(
      id: preview.id,
      name: preview.name,
      categoryId: _slug(categoryLabel),
      categoryLabel: categoryLabel,
      salePrice: preview.price,
      mrp: preview.price,
      discountPercent: 0,
      imageColor: preview.imageColor,
      placeholderIcon: preview.placeholderIcon,
      quantityLabel: '1 unit',
      imageUrl: preview.imageUrl,
      rating: shop.rating,
      reviewCountLabel: shop.reviewCount,
      etaLabel: _etaFor(shop),
      isVeg: _vegFor(shop, preview.id, preview.name),
    );
  }

  static List<ShopCatalogueCategory> _categoriesFrom(
    ShopItem shop,
    List<ShopCatalogueProduct> products,
  ) {
    final seen = <String>{};
    final categories = <ShopCatalogueCategory>[
      ShopCatalogueCategory(
        id: ShopCatalogueCategory.allId,
        label: 'All',
        imageColor: shop.imageColor,
        placeholderIcon: shop.placeholderIcon,
        imageUrl: shop.imageUrl,
      ),
    ];

    for (final product in products) {
      if (!seen.add(product.categoryId)) continue;
      categories.add(
        ShopCatalogueCategory(
          id: product.categoryId,
          label: product.categoryLabel,
          imageColor: product.imageColor,
          placeholderIcon: product.placeholderIcon,
          imageUrl: product.imageUrl,
        ),
      );
    }
    return categories;
  }

  static String _categoryLabelFrom(List<String> breadcrumbs, ShopItem shop) {
    if (breadcrumbs.length >= 3) {
      const generic = {'home', 'grocery', 'electronics', 'fashion', 'deals'};
      final primary = breadcrumbs[1];
      if (generic.contains(primary.toLowerCase())) {
        return breadcrumbs[2];
      }
      return primary;
    }
    if (breadcrumbs.length >= 2) return breadcrumbs[1];
    return shop.category ?? 'Products';
  }

  static String _slug(String label) {
    return label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
  }

  static String _formatReviews(int count) {
    if (count >= 100000) {
      final lac = count / 100000;
      return '${lac.toStringAsFixed(lac >= 10 ? 0 : 1).replaceAll('.0', '')} lac';
    }
    if (count >= 1000) {
      final thousands = count / 1000;
      return '${thousands.toStringAsFixed(thousands >= 10 ? 0 : 1).replaceAll('.0', '')}K';
    }
    return '$count';
  }

  static String _etaFor(ShopItem shop) {
    final distance = shop.distance ?? '';
    final digits = int.tryParse(distance.replaceAll(RegExp(r'[^\d]'), '')) ?? 8;
    if (distance.contains('km')) {
      return '${(14 + digits * 4).clamp(16, 40)} mins';
    }
    return '${(10 + (digits / 80).round()).clamp(8, 22)} mins';
  }

  static String? _promoFor(int discountPercent) {
    if (discountPercent >= 25) return 'Lowest in 30 days';
    if (discountPercent > 0) return '$discountPercent% OFF on MRP';
    return null;
  }

  static bool? _vegFor(ShopItem shop, String id, String name) {
    if (shop.category != 'Grocery' && !shop.isRestaurant) return null;
    final haystack = '$id $name'.toLowerCase();
    const nonVeg = ['chicken', 'mutton', 'egg', 'non-veg', 'nugget', 'fish'];
    if (nonVeg.any(haystack.contains)) return false;
    return true;
  }

  static List<ShopCatalogueProduct> _extrasFor(ShopItem shop) {
    switch (shop.id) {
      case 'smart-bazaar':
      case 'fresh-mart':
        return _groceryExtras(shop);
      case 'punjabi-dhaba':
        return _dhabaExtras(shop);
      case 'city-pharmacy':
        return _pharmacyExtras(shop);
      default:
        return const [];
    }
  }

  static List<ShopCatalogueProduct> _groceryExtras(ShopItem shop) {
    final eta = _etaFor(shop);
    ShopCatalogueProduct item({
      required String key,
      required String name,
      required String category,
      required String sale,
      required String mrp,
      required int off,
      required Color color,
      required IconData icon,
      required String image,
      String qty = '1 unit',
      double rating = 4.4,
      String reviews = '1.2K',
      int? stock,
      int? options,
      bool veg = true,
      bool ad = false,
    }) {
      return ShopCatalogueProduct(
        id: '${shop.id}-$key',
        name: name,
        categoryId: _slug(category),
        categoryLabel: category,
        salePrice: sale,
        mrp: mrp,
        discountPercent: off,
        imageColor: color,
        placeholderIcon: icon,
        quantityLabel: qty,
        imageUrl: image,
        rating: rating,
        reviewCountLabel: reviews,
        etaLabel: eta,
        promoLabel: _promoFor(off),
        stockLeft: stock,
        optionCount: options,
        galleryCount: 2,
        isVeg: veg,
        isAd: ad,
      );
    }

    return [
      item(
        key: 'maggi',
        name: 'Maggi 2-Minute Masala Noodles',
        category: 'Noodles',
        sale: '₹39',
        mrp: '₹48',
        off: 19,
        color: const Color(0xFFB45309),
        icon: LucideIcons.soup,
        image:
            'https://images.unsplash.com/photo-1612929635977-2c1d7794c0d2?w=600&q=80',
        qty: '70 g',
        rating: 4.6,
        reviews: '4.2 lac',
        options: 2,
        ad: true,
      ),
      item(
        key: 'yippee',
        name: 'Yippee Magic Masala Noodles',
        category: 'Noodles',
        sale: '₹48',
        mrp: '₹60',
        off: 20,
        color: const Color(0xFFEA580C),
        icon: LucideIcons.soup,
        image:
            'https://images.unsplash.com/photo-1585032226651-759b368d7246?w=600&q=80',
        qty: '70 g',
        rating: 4.5,
        reviews: '86K',
        options: 2,
      ),
      item(
        key: 'samosa',
        name: 'Frozen Veg Samosa Pack',
        category: 'Frozen Veg Snacks',
        sale: '₹129',
        mrp: '₹159',
        off: 19,
        color: const Color(0xFFCA8A04),
        icon: LucideIcons.cookingPot,
        image:
            'https://images.unsplash.com/photo-1601050690597-df0568f70950?w=600&q=80',
        qty: '400 g',
        rating: 4.3,
        reviews: '12K',
      ),
      item(
        key: 'tikki',
        name: 'Frozen Aloo Tikki',
        category: 'Frozen Veg Snacks',
        sale: '₹99',
        mrp: '₹135',
        off: 27,
        color: const Color(0xFFA16207),
        icon: LucideIcons.cookingPot,
        image:
            'https://images.unsplash.com/photo-1606491956689-2ea866880c84?w=600&q=80',
        qty: '300 g',
        rating: 4.4,
        reviews: '9.4K',
        stock: 1,
      ),
      item(
        key: 'penne',
        name: 'Penne Pasta Durum Wheat',
        category: 'Pasta',
        sale: '₹89',
        mrp: '₹120',
        off: 26,
        color: const Color(0xFFF59E0B),
        icon: LucideIcons.wheat,
        image:
            'https://images.unsplash.com/photo-1551462147-ff29053bfc14?w=600&q=80',
        qty: '500 g',
        rating: 4.5,
        reviews: '21K',
      ),
      item(
        key: 'nuggets',
        name: 'Frozen Chicken Nuggets',
        category: 'Frozen Non-Veg Snacks',
        sale: '₹189',
        mrp: '₹249',
        off: 24,
        color: const Color(0xFF9A3412),
        icon: LucideIcons.drumstick,
        image:
            'https://images.unsplash.com/photo-1562967914-608f82629710?w=600&q=80',
        qty: '400 g',
        rating: 4.2,
        reviews: '7.8K',
        veg: false,
      ),
      item(
        key: 'soup',
        name: 'Tomato Soup Instant Mix',
        category: 'Soup',
        sale: '₹45',
        mrp: '₹65',
        off: 31,
        color: const Color(0xFFDC2626),
        icon: LucideIcons.soup,
        image:
            'https://images.unsplash.com/photo-1547592166-23acba778fcd?w=600&q=80',
        qty: '50 g',
        rating: 4.4,
        reviews: '5.1K',
      ),
      item(
        key: 'poha',
        name: 'Ready to Eat Poha',
        category: 'Ready to Eat',
        sale: '₹55',
        mrp: '₹70',
        off: 21,
        color: const Color(0xFFD97706),
        icon: LucideIcons.utensils,
        image:
            'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?w=600&q=80',
        qty: '80 g',
        rating: 4.3,
        reviews: '3.6K',
      ),
      item(
        key: 'milk',
        name: 'Amul Taaza Toned Milk',
        category: 'Dairy',
        sale: '₹28',
        mrp: '₹30',
        off: 7,
        color: const Color(0xFF1D4ED8),
        icon: LucideIcons.cupSoda,
        image:
            'https://images.unsplash.com/photo-1563636619-e9143da7973b?w=600&q=80',
        qty: '500 ml',
        rating: 4.7,
        reviews: '2.1 lac',
      ),
      item(
        key: 'detergent',
        name: 'Surf Excel Easy Wash',
        category: 'Household',
        sale: '₹199',
        mrp: '₹245',
        off: 19,
        color: const Color(0xFF2563EB),
        icon: LucideIcons.sparkles,
        image:
            'https://images.unsplash.com/photo-1583947215259-38e31be8751f?w=600&q=80',
        qty: '1 kg',
        rating: 4.6,
        reviews: '54K',
      ),
    ];
  }

  static List<ShopCatalogueProduct> _dhabaExtras(ShopItem shop) {
    final eta = _etaFor(shop);
    ShopCatalogueProduct item({
      required String key,
      required String name,
      required String category,
      required String sale,
      required String mrp,
      required int off,
      required Color color,
      required String image,
      String qty = '1 plate',
      bool veg = true,
      double rating = 4.5,
    }) {
      return ShopCatalogueProduct(
        id: '${shop.id}-$key',
        name: name,
        categoryId: _slug(category),
        categoryLabel: category,
        salePrice: sale,
        mrp: mrp,
        discountPercent: off,
        imageColor: color,
        placeholderIcon: LucideIcons.utensils,
        quantityLabel: qty,
        imageUrl: image,
        rating: rating,
        reviewCountLabel: shop.reviewCount,
        etaLabel: eta,
        promoLabel: _promoFor(off),
        isVeg: veg,
      );
    }

    return [
      item(
        key: 'paneer',
        name: 'Paneer Butter Masala',
        category: 'Mains',
        sale: '₹240',
        mrp: '₹280',
        off: 14,
        color: const Color(0xFFEA580C),
        image:
            'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?w=600&q=80',
      ),
      item(
        key: 'roti',
        name: 'Tandoori Roti',
        category: 'Breads',
        sale: '₹20',
        mrp: '₹25',
        off: 20,
        color: const Color(0xFFB45309),
        image:
            'https://images.unsplash.com/photo-1565557623262-b51c2513a641?w=600&q=80',
        qty: '1 pc',
      ),
      item(
        key: 'naan',
        name: 'Butter Naan',
        category: 'Breads',
        sale: '₹40',
        mrp: '₹50',
        off: 20,
        color: const Color(0xFF9A3412),
        image:
            'https://images.unsplash.com/photo-1601050690117-94f5f6b8400d?w=600&q=80',
        qty: '1 pc',
      ),
      item(
        key: 'lassi',
        name: 'Sweet Lassi',
        category: 'Beverages',
        sale: '₹70',
        mrp: '₹80',
        off: 13,
        color: const Color(0xFFF59E0B),
        image:
            'https://images.unsplash.com/photo-1572490122747-3968b75cc699?w=600&q=80',
        qty: '300 ml',
        rating: 4.7,
      ),
      item(
        key: 'seekh',
        name: 'Chicken Seekh Kebab',
        category: 'Starters',
        sale: '₹260',
        mrp: '₹320',
        off: 19,
        color: const Color(0xFF7C2D12),
        image:
            'https://images.unsplash.com/photo-1599487488170-d11ec9c172f0?w=600&q=80',
        qty: '6 pcs',
        veg: false,
      ),
    ];
  }

  static List<ShopCatalogueProduct> _pharmacyExtras(ShopItem shop) {
    final eta = _etaFor(shop);
    ShopCatalogueProduct item({
      required String key,
      required String name,
      required String category,
      required String sale,
      required String mrp,
      required int off,
      required String image,
      String qty = '1 pack',
    }) {
      return ShopCatalogueProduct(
        id: '${shop.id}-$key',
        name: name,
        categoryId: _slug(category),
        categoryLabel: category,
        salePrice: sale,
        mrp: mrp,
        discountPercent: off,
        imageColor: const Color(0xFF059669),
        placeholderIcon: LucideIcons.pill,
        quantityLabel: qty,
        imageUrl: image,
        rating: 4.5,
        reviewCountLabel: shop.reviewCount,
        etaLabel: eta,
        promoLabel: _promoFor(off),
      );
    }

    return [
      item(
        key: 'dolo',
        name: 'Dolo 650 Tablet',
        category: 'Medicines',
        sale: '₹28',
        mrp: '₹32',
        off: 13,
        image:
            'https://images.unsplash.com/photo-1584308666744-24d5c474f2ae?w=600&q=80',
        qty: '15 tablets',
      ),
      item(
        key: 'vitamin',
        name: 'Vitamin C Chewable',
        category: 'Wellness',
        sale: '₹149',
        mrp: '₹199',
        off: 25,
        image:
            'https://images.unsplash.com/photo-1550572017-edd951b55104?w=600&q=80',
        qty: '60 tablets',
      ),
      item(
        key: 'sanitizer',
        name: 'Hand Sanitizer 500ml',
        category: 'Personal Care',
        sale: '₹99',
        mrp: '₹140',
        off: 29,
        image:
            'https://images.unsplash.com/photo-1584483720412-ce931f4bdb40?w=600&q=80',
        qty: '500 ml',
      ),
    ];
  }
}
