import 'package:flutter/material.dart';

import '../../cart/data/cart_formatters.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../categories/data/categories_models.dart';
import '../../home/data/home_feed_models.dart';
import '../../search/data/search_models.dart';
import '../../shops/data/shops_models.dart';
import 'discovery_models.dart';

abstract final class VendorUiMapper {
  static Color _colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    final palette = [
      const Color(0xFF7C2D12),
      const Color(0xFF065F46),
      const Color(0xFF334155),
      const Color(0xFF7C3AED),
      const Color(0xFF1D4ED8),
      const Color(0xFFBE123C),
    ];
    return palette[hash % palette.length];
  }

  static IconData _iconFor(String? category, {String? vendorKind}) {
    final value = (category ?? vendorKind ?? '').toLowerCase();
    if (value.contains('grocery') || value.contains('kirana')) {
      return LucideIcons.shoppingBasket;
    }
    if (value.contains('restaurant') || value.contains('food')) {
      return LucideIcons.utensils;
    }
    if (value.contains('pharmacy') || value.contains('chemist')) {
      return LucideIcons.pill;
    }
    if (value.contains('electronic') || value.contains('mobile')) {
      return LucideIcons.tv;
    }
    if (value.contains('salon') || value.contains('groom')) {
      return LucideIcons.scissors;
    }
    if (value.contains('service')) {
      return LucideIcons.wrench;
    }
    return LucideIcons.store;
  }

  static ShopItem toShopItem(DiscoveryVendor vendor) {
    return ShopItem(
      id: vendor.id,
      name: vendor.name,
      imageColor: _colorFor(vendor.id),
      placeholderIcon: _iconFor(vendor.category, vendorKind: vendor.vendorKind),
      imageUrl: vendor.imageUrl,
      coverImageUrl: vendor.coverImageUrl,
      coverMedia: vendor.coverMedia,
      offer: vendor.offer,
      category: vendor.category,
      rating: vendor.rating,
      reviewCount: vendor.reviewCount.toString(),
      distance: vendor.distance,
      isOpen: vendor.isOpen,
      operationalStatus: vendor.operationalStatus,
      openTill: vendor.openTill,
      opensAt: vendor.opensAt,
      isVerified: vendor.isVerified,
      isSponsored: vendor.isSponsored,
      locality: vendor.locality,
      nazdikwalaId: vendor.nazdikwalaId,
      supportsDelivery: vendor.supportsDelivery,
      supportsBooking: vendor.supportsBooking,
      completedOrdersCount: vendor.completedOrdersCount,
      phone: vendor.phone,
      latitude: vendor.latitude,
      longitude: vendor.longitude,
      address: vendor.address,
    );
  }

  static HomeSellerItem toHomeSeller(DiscoveryVendor vendor) {
    return HomeSellerItem(
      name: vendor.name,
      category: vendor.category ?? 'Local shop',
      distance: vendor.distance ?? 'Nearby',
      rating: vendor.rating,
      imageColor: _colorFor(vendor.id),
      placeholderIcon: _iconFor(vendor.category, vendorKind: vendor.vendorKind),
      shopId: vendor.id,
      imageUrl: vendor.imageUrl,
      badgeLabel: vendor.isSponsored ? 'Sponsored' : null,
      offerLabel: vendor.offer,
    );
  }

  static HomeProductItem toHomeProduct(DiscoveryProduct product) {
    String formatMinor(int minor) => '₹${(minor / 100).round()}';

    return HomeProductItem(
      id: product.id,
      name: product.name,
      shortName: product.subtitle,
      originalPrice: formatMinor(product.mrpMinor),
      salePrice: formatMinor(product.priceMinor),
      discountPercent: product.discountPercent,
      imageColor: _colorFor(product.id),
      placeholderIcon: LucideIcons.package,
      imageUrl: product.imageUrl,
      shopId: product.vendorId,
      rating: product.rating,
    );
  }

  static ShopProductPreview toShopProductPreview(DiscoveryProduct product) {
    return ShopProductPreview(
      id: product.id,
      name: product.name,
      price: '₹${(product.priceMinor / 100).round()}',
      imageColor: _colorFor(product.id),
      placeholderIcon: LucideIcons.package,
      imageUrl: product.imageUrl,
    );
  }

  static ShopDetail toShopDetail(
    DiscoveryVendor vendor,
    List<DiscoveryProduct> products,
  ) {
    final shop = toShopItem(vendor);
    return ShopDetail(
      shop: shop,
      highlights: const [],
      products: products.map(toShopProductPreview).toList(),
      offers: vendor.offer == null
          ? const []
          : [ShopOffer(title: vendor.offer!, subtitle: 'Available now')],
      reviews: const [],
      about: vendor.about ?? vendor.description,
      catalogueCount: products.length,
    );
  }

  static SearchResultItem toSearchResultFromProduct(SearchProductHit hit) {
    return SearchResultItem(
      name: hit.product.name,
      specification: hit.product.subtitle ?? hit.vendor.category ?? 'Product',
      price: '₹${(hit.product.priceMinor / 100).round()}',
      sellerName: hit.vendor.name,
      sellerRating: hit.vendor.rating,
      distance: hit.vendor.distance ?? 'Nearby',
      imageColor: _colorFor(hit.product.id),
      placeholderIcon: LucideIcons.package,
      imageUrl: hit.product.imageUrl,
      productId: hit.product.id,
      shopId: hit.vendor.id,
      isSponsored: hit.vendor.isSponsored,
      matchLabel: hit.vendor.matchLabel,
      badge: searchBadgeFromMatchLabel(hit.vendor.matchLabel),
    );
  }

  static SearchResultItem toSearchResultFromVendor(DiscoveryVendor vendor) {
    final product = vendor.matchedProduct;
    if (product != null) {
      return SearchResultItem(
        name: product.name,
        specification: product.subtitle ?? vendor.category ?? vendor.name,
        price: '₹${(product.priceMinor / 100).round()}',
        sellerName: vendor.name,
        sellerRating: vendor.rating,
        distance: vendor.distance ?? 'Nearby',
        imageColor: _colorFor(product.id),
        placeholderIcon: LucideIcons.package,
        imageUrl: product.imageUrl ?? vendor.imageUrl,
        productId: product.id,
        shopId: vendor.id,
        isSponsored: vendor.isSponsored,
        matchLabel: vendor.matchLabel,
        badge: searchBadgeFromMatchLabel(vendor.matchLabel),
      );
    }

    return SearchResultItem(
      name: vendor.name,
      specification: vendor.category ?? 'Shop',
      category: _categoryLabel(vendor),
      serviceVendor: vendor.vendorKind == 'SERVICE_PROVIDER' ? vendor : null,
      price: vendor.offer ?? '',
      sellerName: vendor.name,
      sellerRating: vendor.rating,
      distance: vendor.distance ?? 'Nearby',
      imageColor: _colorFor(vendor.id),
      placeholderIcon: _iconFor(vendor.category, vendorKind: vendor.vendorKind),
      imageUrl: vendor.imageUrl,
      shopId: vendor.id,
      isSponsored: vendor.isSponsored,
      matchLabel: vendor.matchLabel,
      badge: searchBadgeFromMatchLabel(vendor.matchLabel),
    );
  }

  static String _categoryLabel(DiscoveryVendor vendor) {
    final category = vendor.category?.trim() ?? '';
    if (category.isNotEmpty) {
      return category[0].toUpperCase() + category.substring(1);
    }
    return switch (vendor.vendorKind) {
      'RESTAURANT' => 'Restaurant',
      'SERVICE' => 'Services',
      _ => 'Local shop',
    };
  }

  static ExploreTile toExploreTileFromVendor(DiscoveryVendor vendor) {
    return ExploreTile(
      id: vendor.id,
      kind: ExploreTileKind.shop,
      title: vendor.name,
      chipId: ExploreChipId.shops,
      imageColor: _colorFor(vendor.id),
      placeholderIcon: _iconFor(vendor.category, vendorKind: vendor.vendorKind),
      subtitle: vendor.category,
      imageUrl: vendor.imageUrl,
      isSponsored: vendor.isSponsored,
      shopId: vendor.id,
      distance: vendor.distance,
      distanceMeters: vendor.distanceMeters,
      offer: vendor.offer,
      rating: vendor.rating,
      category: vendor.category,
      isOpen: vendor.isOpen,
      isLateNight: vendor.isLateNight,
      isFavorite: vendor.isFavorite,
      reviewCount: vendor.reviewCount,
    );
  }

  static ExploreTile toExploreTileFromProduct(SearchProductHit hit) {
    return ExploreTile(
      id: hit.product.id,
      kind: ExploreTileKind.product,
      title: hit.product.name,
      chipId: ExploreChipId.products,
      imageColor: _colorFor(hit.product.id),
      placeholderIcon: LucideIcons.package,
      subtitle: hit.product.subtitle,
      imageUrl: hit.product.imageUrl,
      productId: hit.product.id,
      shopId: hit.vendor.id,
      sellerName: hit.vendor.name,
      distance: hit.vendor.distance,
      distanceMeters: hit.vendor.distanceMeters,
      rating: hit.product.rating,
      reviewCount: hit.product.reviewCount,
      isOpen: hit.vendor.isOpen,
      isLateNight: hit.vendor.isLateNight,
      price: _inr(hit.product.priceMinor),
      originalPrice: hit.product.mrpMinor > hit.product.priceMinor
          ? _inr(hit.product.mrpMinor)
          : null,
      offer: hit.product.discountPercent > 0
          ? '${hit.product.discountPercent}% OFF'
          : null,
    );
  }

  static String _inr(int minor) => CartFormatters.inr((minor / 100).round());

  static CategoryTileData toCategoryTile(DiscoveryCategory category) {
    return CategoryTileData(
      id: category.slug,
      label: category.name,
      backgroundColor: _colorFor(category.slug).withValues(alpha: 0.12),
      placeholderIcon: _iconFor(category.name, vendorKind: category.vendorKind),
      imageUrl: category.imageUrl ?? _shopCategoryImages[category.slug],
      route: null,
      categorySlug: category.slug,
    );
  }

  static CategorySpotlightStore toCategorySpotlight(DiscoveryVendor vendor) {
    return CategorySpotlightStore(
      id: vendor.id,
      title: vendor.name,
      backgroundColor: _colorFor(vendor.id).withValues(alpha: 0.12),
      placeholderIcon: _iconFor(vendor.category, vendorKind: vendor.vendorKind),
      // Shops without a photo show their category artwork.
      imageUrl:
          vendor.coverImageUrl ??
          vendor.imageUrl ??
          _shopCategoryImages[_slug(vendor.category)],
      shopId: vendor.id,
      category: vendor.category,
      distance: vendor.distance,
      rating: vendor.rating.toDouble(),
      isOpen: vendor.isOpen,
      offer: vendor.offer,
    );
  }

  static String _slug(String? name) => (name ?? '')
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'^-|-$'), '');

  static const _shopCategoryImages = {
    'electronics-mobiles': 'assets/images/categories/electronics-mobiles.webp',
    'fashion-clothing': 'assets/images/categories/fashion-clothing.webp',
    'footwear': 'assets/images/categories/footwear.webp',
    'fruits-vegetables': 'assets/images/categories/fruits-vegetables.webp',
    'gifts-flowers': 'assets/images/categories/gifts-flowers.webp',
    'grocery-kirana': 'assets/images/categories/grocery-kirana.webp',
    'hardware-paints': 'assets/images/categories/hardware-paints.webp',
    'home-decor': 'assets/images/categories/home-decor.webp',
    'hotels-stays': 'assets/images/categories/hotels-stays.webp',
    'jewellery': 'assets/images/categories/jewellery.webp',
    'pharmacy-chemist': 'assets/images/categories/pharmacy-chemist.webp',
    'pg-rooms': 'assets/images/categories/pg-rooms.webp',
    'stationery-books': 'assets/images/categories/stationery-books.webp',
    'ac-appliance-repair': 'assets/images/categories/ac-appliance-repair.webp',
    'carpenters-furniture':
        'assets/images/categories/carpenters-furniture.webp',
    'cleaning-pest-control':
        'assets/images/categories/cleaning-pest-control.webp',
    'cooks-catering': 'assets/images/categories/cooks-catering.webp',
    'electricians': 'assets/images/categories/electricians.webp',
    'movers-packers': 'assets/images/categories/movers-packers.webp',
    'painters': 'assets/images/categories/painters.webp',
    'plumbers': 'assets/images/categories/plumbers.webp',
    'salons-grooming': 'assets/images/categories/salons-grooming.webp',
    'tailoring-alterations':
        'assets/images/categories/tailoring-alterations.webp',
    'bakery-sweets': 'assets/images/categories/bakery-sweets.webp',
    'cafe-beverages': 'assets/images/categories/cafe-beverages.webp',
    'restaurant-food': 'assets/images/categories/restaurant-food.webp',
  };
}
