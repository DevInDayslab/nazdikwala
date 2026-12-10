import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/data/home_feed_models.dart';
import '../../home/data/home_mock_data.dart';
import '../../shops/data/shops_mock_data.dart';
import '../../shops/data/shops_models.dart';
import 'search_models.dart';

abstract final class SearchMockData {
  static const recentSearches = [
    'Shiv Electronics',
    'AC repair',
    'Fresh vegetables',
    'Punjabi Dhaba',
  ];

  static const trending = [
    SearchTrendingTag(label: '#NearbyShops', query: 'electronics'),
    SearchTrendingTag(label: '#ACRepair', query: 'AC repair'),
    SearchTrendingTag(label: '#GroceryDeals', query: 'grocery'),
    SearchTrendingTag(label: '#PartTimeJobs', query: 'part time'),
    SearchTrendingTag(label: '#HomeSalon', query: 'salon'),
    SearchTrendingTag(label: '#PunjabiFood', query: 'punjabi dhaba'),
  ];

  static const popularCategories = [
    SearchPopularCategory(
      id: 'shop',
      label: 'Shop',
      icon: LucideIcons.store,
      iconColor: AppColors.categoryShop,
      iconBgColor: AppColors.categoryShopBg,
      query: 'shops',
      route: AppRoutes.shopsNearYou,
    ),
    SearchPopularCategory(
      id: 'services',
      label: 'Services',
      icon: LucideIcons.wrench,
      iconColor: AppColors.categoryServices,
      iconBgColor: AppColors.categoryServicesBg,
      query: 'AC repair',
      route: AppRoutes.urbanServices,
    ),
    SearchPopularCategory(
      id: 'jobs',
      label: 'Jobs',
      icon: LucideIcons.briefcase,
      iconColor: AppColors.categoryJobs,
      iconBgColor: AppColors.categoryJobsBg,
      query: 'part time job',
      route: AppRoutes.jobsNearYou,
    ),
    SearchPopularCategory(
      id: 'food',
      label: 'Food',
      icon: LucideIcons.utensils,
      iconColor: AppColors.categoryFood,
      iconBgColor: AppColors.categoryFoodBg,
      query: 'punjabi dhaba',
      route: AppRoutes.punjabiDhaba,
    ),
    SearchPopularCategory(
      id: 'fun',
      label: 'Fun',
      icon: LucideIcons.ticket,
      iconColor: AppColors.categoryFun,
      iconBgColor: AppColors.categoryFunBg,
      query: 'events',
      route: AppRoutes.localEvents,
    ),
    SearchPopularCategory(
      id: 'stay',
      label: 'Stay',
      icon: LucideIcons.building2,
      iconColor: AppColors.categoryStay,
      iconBgColor: AppColors.categoryStayBg,
      query: 'hotels',
      route: '${AppRoutes.shopsNearYou}?category=hotels-stays',
    ),
  ];

  static const filters = [
    SearchFilterChipData(id: 'ton', label: '2 Ton'),
    SearchFilterChipData(id: 'type', label: 'Split AC'),
    SearchFilterChipData(id: 'tech', label: 'Inverter'),
  ];

  static const results = [
    SearchResultItem(
      name: 'O General 2 Ton Split AC',
      specification: 'Inverter · Copper Condenser',
      price: '₹47,499',
      sellerName: 'Shiv Electronics',
      sellerRating: 4.7,
      distance: '1.2 km',
      badge: SearchResultBadgeType.exactMatch,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.airVent,
      productId: 'o-general-ac',
      shopId: 'shiv-electronics',
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-39a7252959d0?w=400&q=80',
    ),
    SearchResultItem(
      name: 'Daikin 2 Ton Split AC',
      specification: 'Inverter · Copper Condenser',
      price: '₹49,999',
      sellerName: 'Ravi Electronics',
      sellerRating: 4.5,
      distance: '1.5 km',
      badge: SearchResultBadgeType.topRatedSeller,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.airVent,
      productId: 'daikin-ac',
      imageUrl:
          'https://images.unsplash.com/photo-1585771724684-38269c663806?w=400&q=80',
    ),
    SearchResultItem(
      name: 'iPhone 15 128GB',
      specification: 'Electronics · Smartphone',
      price: '₹69,999',
      sellerName: 'Shiv Electronics',
      sellerRating: 4.8,
      distance: '180 m',
      badge: SearchResultBadgeType.topRatedSeller,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.smartphone,
      productId: 'iphone-15',
      shopId: 'shiv-electronics',
      imageUrl: 'assets/images/home/product_iphone.jpg',
    ),
    SearchResultItem(
      name: 'Fresh Vegetables Pack',
      specification: 'Grocery · Daily essentials',
      price: '₹149',
      sellerName: 'Fresh Mart',
      sellerRating: 4.7,
      distance: '320 m',
      imageColor: Color(0xFF065F46),
      placeholderIcon: LucideIcons.leaf,
      productId: 'fresh-vegetables-pack',
      shopId: 'fresh-mart',
      imageUrl:
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=600&q=80',
    ),
    SearchResultItem(
      name: 'Running Shoes',
      specification: 'Footwear · Sports',
      price: '₹3,499',
      sellerName: 'Style Studio',
      sellerRating: 4.6,
      distance: '900 m',
      imageColor: Color(0xFFDC2626),
      placeholderIcon: LucideIcons.footprints,
      productId: 'running-shoes',
      imageUrl: 'assets/images/home/product_shoes.jpg',
    ),
    SearchResultItem(
      name: 'Punjabi Thali',
      specification: 'Restaurant · North Indian',
      price: '₹249',
      sellerName: 'Punjabi Dhaba',
      sellerRating: 4.5,
      distance: '1.2 km',
      badge: SearchResultBadgeType.topRatedSeller,
      imageColor: Color(0xFFB45309),
      placeholderIcon: LucideIcons.utensils,
      shopId: 'punjabi-dhaba',
      imageUrl: 'assets/images/home/seller_restaurant.jpg',
    ),
    SearchResultItem(
      name: 'AC Repair at Home',
      specification: 'Service · Same day visit',
      price: '₹299',
      sellerName: 'Shiv Electronics',
      sellerRating: 4.7,
      distance: '1.2 km',
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.wrench,
      shopId: 'shiv-electronics',
      imageUrl: 'assets/images/home/seller_electronics.jpg',
    ),
    SearchResultItem(
      name: 'Haircut & Styling',
      specification: 'Salon · 45 mins',
      price: '₹399',
      sellerName: 'Style Studio',
      sellerRating: 4.6,
      distance: '900 m',
      imageColor: Color(0xFFDB2777),
      placeholderIcon: LucideIcons.sparkles,
      shopId: 'style-studio',
      imageUrl: 'assets/images/home/seller_salon.jpg',
    ),
    SearchResultItem(
      name: 'Store Helper (Part-time)',
      specification: 'Job · Evening shift',
      price: '₹12,000',
      sellerName: 'Fresh Mart',
      sellerRating: 4.7,
      distance: '320 m',
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.briefcase,
      shopId: 'fresh-mart',
      imageUrl: 'assets/images/home/seller_grocery.jpg',
    ),
  ];

  static const lockedRegion = SearchLockedRegionData(
    city: 'Indore',
    resultCount: 128,
    subtitle: 'More sellers, better prices nearby',
    unlockLabel: 'Unlock to see Indore & beyond',
  );

  static List<HomeSellerItem> get suggestedSellers => HomeMockData.topSellers;

  static const exploreChips = [
    ExploreChipData(id: ExploreChipId.all, label: 'All'),
    ExploreChipData(id: ExploreChipId.shops, label: 'Shops'),
    ExploreChipData(id: ExploreChipId.products, label: 'Products'),
    ExploreChipData(id: ExploreChipId.food, label: 'Food'),
    ExploreChipData(id: ExploreChipId.services, label: 'Services'),
  ];

  static const _sponsoredProductIds = {'iphone-15', 'daily-essentials'};

  static final List<ExploreTile> exploreTiles = _buildExploreTiles();

  static List<ExploreTile> exploreTilesFor(ExploreChipId chip) {
    if (chip == ExploreChipId.all) {
      return exploreTiles;
    }
    return exploreTiles.where((tile) => tile.chipId == chip).toList();
  }

  static ExploreChipId _chipForCategory(String category) {
    final value = category.toLowerCase();
    if (value.contains('restaurant') || value.contains('food')) {
      return ExploreChipId.food;
    }
    if (value.contains('salon') ||
        value.contains('tailor') ||
        value.contains('service')) {
      return ExploreChipId.services;
    }
    return ExploreChipId.shops;
  }

  static ExploreChipId _chipForProduct(HomeProductItem product) {
    final value = '${product.name} ${product.shortName ?? ''}'.toLowerCase();
    if (value.contains('veg') || value.contains('food')) {
      return ExploreChipId.food;
    }
    return ExploreChipId.products;
  }

  static SearchResultItem? _resultForProduct(String productId) {
    for (final item in results) {
      if (item.productId == productId) {
        return item;
      }
    }
    return null;
  }

  static ExploreTile _tileFromProduct(HomeProductItem product) {
    final match = _resultForProduct(product.id);
    return ExploreTile(
      id: 'product-${product.id}',
      kind: ExploreTileKind.product,
      title: product.cardLabel,
      subtitle: product.salePrice,
      chipId: _chipForProduct(product),
      imageColor: product.imageColor,
      placeholderIcon: product.placeholderIcon,
      imageUrl: product.imageUrl,
      isSponsored: _sponsoredProductIds.contains(product.id),
      productId: product.id,
      shopId: match?.shopId,
      sellerName: match?.sellerName,
      distance: match?.distance,
      offer: product.salePrice,
      ctaLabel: 'View product',
      rating: product.rating,
      price: product.salePrice,
      originalPrice: product.originalPrice,
    );
  }

  static ExploreTile _tileFromSeller(HomeSellerItem seller) {
    return ExploreTile(
      id: 'shop-${seller.shopId ?? seller.name}',
      kind: ExploreTileKind.shop,
      title: seller.name,
      subtitle: seller.distance,
      chipId: _chipForCategory(seller.category),
      imageColor: seller.imageColor,
      placeholderIcon: seller.placeholderIcon,
      imageUrl: seller.imageUrl,
      shopId: seller.shopId,
      sellerName: seller.name,
      distance: seller.distance,
      offer: seller.offerLabel,
      ctaLabel: 'Shop Now',
      rating: seller.rating,
      category: seller.category,
    );
  }

  static ExploreTile _tileFromShop(ShopItem shop) {
    return ExploreTile(
      id: 'shop-${shop.id}',
      kind: ExploreTileKind.shop,
      title: shop.name,
      subtitle: shop.offer ?? shop.distance,
      chipId: _chipForCategory(shop.category ?? ''),
      imageColor: shop.imageColor,
      placeholderIcon: shop.placeholderIcon,
      imageUrl: shop.coverImageUrl ?? shop.imageUrl,
      isSponsored: shop.isSponsored,
      shopId: shop.id,
      sellerName: shop.name,
      distance: shop.distance,
      offer: shop.offer,
      ctaLabel: 'Shop Now',
      rating: shop.rating,
      category: shop.category,
      isOpen: shop.isOpen,
      reviewCount: int.tryParse(shop.reviewCount ?? ''),
    );
  }

  static List<ExploreTile> _buildExploreTiles() {
    final products = HomeMockData.topProducts.map(_tileFromProduct).toList();
    final sponsoredShopIds = {
      for (final shop in ShopsMockData.sponsoredShops) shop.id,
    };
    final sellers = HomeMockData.topSellers
        .where(
          (seller) =>
              seller.shopId == null ||
              !sponsoredShopIds.contains(seller.shopId),
        )
        .map(_tileFromSeller)
        .toList();
    final seenShopIds = {
      for (final seller in sellers)
        if (seller.shopId != null) seller.shopId!,
    };
    final extraShops = ShopsMockData.topRatedShops
        .where(
          (shop) =>
              !sponsoredShopIds.contains(shop.id) &&
              !seenShopIds.contains(shop.id),
        )
        .map(_tileFromShop)
        .toList();

    final organic = <ExploreTile>[];
    final longest = [
      products.length,
      sellers.length,
      extraShops.length,
    ].reduce((a, b) => a > b ? a : b);
    for (var i = 0; i < longest; i++) {
      if (i < products.length) {
        organic.add(products[i]);
      }
      if (i < sellers.length) {
        organic.add(sellers[i]);
      }
      if (i < extraShops.length) {
        organic.add(extraShops[i]);
      }
    }

    final sponsored = ShopsMockData.sponsoredShops.map(_tileFromShop).toList();
    final mixed = <ExploreTile>[];
    var sponsoredIndex = 0;
    for (var i = 0; i < organic.length; i++) {
      mixed.add(organic[i]);
      if ((i + 1) % 4 == 0 && sponsoredIndex < sponsored.length) {
        mixed.add(sponsored[sponsoredIndex++]);
      }
    }
    while (sponsoredIndex < sponsored.length) {
      mixed.add(sponsored[sponsoredIndex++]);
    }
    return mixed;
  }

  static String _normalize(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  static List<SearchResultItem> resultsFor(String query) {
    final q = _normalize(query);
    if (q.isEmpty) {
      return const [];
    }

    final words = q.split(' ').where((word) => word.length > 2);
    return results.where((item) {
      final haystack = _normalize(
        '${item.name} ${item.sellerName} ${item.specification}',
      );
      if (haystack.contains(q)) {
        return true;
      }
      return words.isNotEmpty && words.every(haystack.contains);
    }).toList();
  }
}
