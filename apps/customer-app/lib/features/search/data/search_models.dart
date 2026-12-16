import 'package:flutter/material.dart';

import '../../discovery/data/discovery_models.dart';

enum SearchResultBadgeType { exactMatch, topRatedSeller, nearby, bestseller }

SearchResultBadgeType? searchBadgeFromMatchLabel(String? matchLabel) {
  if (matchLabel == null || matchLabel.trim().isEmpty) {
    return null;
  }

  switch (matchLabel.trim().toLowerCase()) {
    case 'exact match':
      return SearchResultBadgeType.exactMatch;
    case 'top rated seller':
      return SearchResultBadgeType.topRatedSeller;
    case 'nearby':
      return SearchResultBadgeType.nearby;
    case 'bestseller':
      return SearchResultBadgeType.bestseller;
    default:
      return null;
  }
}

String searchBadgeLabel(SearchResultBadgeType type) {
  return switch (type) {
    SearchResultBadgeType.exactMatch => 'Exact Match',
    SearchResultBadgeType.topRatedSeller => 'Top Rated Seller',
    SearchResultBadgeType.nearby => 'Nearby',
    SearchResultBadgeType.bestseller => 'Bestseller',
  };
}

class SearchFilterChipData {
  const SearchFilterChipData({required this.id, required this.label});

  final String id;
  final String label;
}

class SearchResultItem {
  const SearchResultItem({
    required this.name,
    required this.specification,
    required this.price,
    required this.sellerName,
    required this.sellerRating,
    required this.distance,
    required this.imageColor,
    required this.placeholderIcon,
    this.badge,
    this.isSponsored = false,
    this.matchLabel,
    this.imageUrl,
    this.productId,
    this.shopId,
    this.adId,
    this.category,
    this.serviceVendor,
  });

  final String name;
  final String specification;
  final String price;
  final String sellerName;
  final double sellerRating;
  final String distance;
  final Color imageColor;
  final IconData placeholderIcon;
  final SearchResultBadgeType? badge;
  final bool isSponsored;
  final String? matchLabel;
  final String? imageUrl;
  final String? productId;
  final String? shopId;
  final String? adId;

  /// The selling shop's kind of business, for results that are the shop itself.
  final String? category;

  /// Set for service providers, which open the booking page.
  final DiscoveryVendor? serviceVendor;
}

const kSearchFreeShopLimit = 10;

List<SearchResultItem> mergeSearchShopResults({
  required List<SearchResultItem> products,
  required List<SearchResultItem> vendors,
  List<SearchResultItem> sponsored = const [],
  int maxUniqueShops = kSearchFreeShopLimit,
  bool capUniqueShops = true,
}) {
  final organic = <SearchResultItem>[];
  final seenShops = <String>{};

  bool canAddShop(String? shopId) {
    if (shopId == null || shopId.isEmpty) {
      return true;
    }
    if (seenShops.contains(shopId) || !capUniqueShops) {
      return true;
    }
    return seenShops.length < maxUniqueShops;
  }

  void remember(String? shopId) {
    if (shopId != null && shopId.isNotEmpty) {
      seenShops.add(shopId);
    }
  }

  for (final item in products) {
    if (!canAddShop(item.shopId)) {
      continue;
    }
    organic.add(item);
    remember(item.shopId);
  }

  for (final item in vendors) {
    final shopId = item.shopId;
    if (shopId != null && seenShops.contains(shopId)) {
      continue;
    }
    if (!canAddShop(shopId)) {
      continue;
    }
    organic.add(item);
    remember(shopId);
  }

  if (sponsored.isEmpty) {
    return organic;
  }

  final sponsoredIds = sponsored
      .map((item) => item.productId ?? item.shopId)
      .whereType<String>()
      .toSet();
  final filteredOrganic = organic.where((item) {
    final id = item.productId ?? item.shopId;
    return id == null || !sponsoredIds.contains(id);
  }).toList();

  seenShops
    ..clear()
    ..addAll(
      filteredOrganic
          .map((item) => item.shopId)
          .whereType<String>()
          .where((id) => id.isNotEmpty),
    );

  final merged = <SearchResultItem>[...filteredOrganic];
  var insertIndex = 1;
  for (final item in sponsored.take(2)) {
    if (!canAddShop(item.shopId)) {
      continue;
    }
    if (insertIndex > merged.length) {
      merged.add(item);
    } else {
      merged.insert(insertIndex, item);
      insertIndex += 4;
    }
    remember(item.shopId);
  }
  return merged;
}

class SearchLockedRegionData {
  const SearchLockedRegionData({
    required this.city,
    required this.resultCount,
    required this.subtitle,
    required this.unlockLabel,
  });

  final String city;
  final int resultCount;
  final String subtitle;
  final String unlockLabel;
}

class SearchPopularCategory {
  const SearchPopularCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    this.query,
    this.route,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String? query;
  final String? route;
}

class SearchTrendingTag {
  const SearchTrendingTag({required this.label, required this.query});

  final String label;
  final String query;
}

enum ExploreTileKind { product, shop }

enum ExploreChipId { all, shops, products, food, services }

class ExploreChipData {
  const ExploreChipData({required this.id, required this.label});

  final ExploreChipId id;
  final String label;
}

class ExploreTile {
  const ExploreTile({
    required this.id,
    required this.kind,
    required this.title,
    required this.chipId,
    required this.imageColor,
    required this.placeholderIcon,
    this.subtitle,
    this.imageUrl,
    this.isSponsored = false,
    this.productId,
    this.shopId,
    this.sellerName,
    this.distance,
    this.distanceMeters,
    this.offer,
    this.ctaLabel,
    this.rating,
    this.category,
    this.isOpen,
    this.isLateNight = false,
    this.isFavorite = false,
    this.reviewCount,
    this.price,
    this.originalPrice,
  });

  final String id;
  final ExploreTileKind kind;
  final String title;
  final ExploreChipId chipId;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? subtitle;
  final String? imageUrl;
  final bool isSponsored;
  final String? productId;
  final String? shopId;
  final String? sellerName;
  final String? distance;

  /// Exact distance from the API; [distance] is rounded for display.
  final int? distanceMeters;
  final String? offer;
  final String? ctaLabel;
  final double? rating;

  /// Shop category, e.g. "Tailoring & Alterations".
  final String? category;

  /// Null when the source does not report opening status.
  final bool? isOpen;
  final bool isLateNight;
  final bool isFavorite;

  /// Number of ratings behind [rating].
  final int? reviewCount;

  /// Product selling price, already formatted (e.g. "₹2,499").
  final String? price;

  /// Product MRP when it is higher than [price].
  final String? originalPrice;

  String get headerTitle => sellerName ?? title;

  String get ctaText {
    final label = ctaLabel;
    if (label != null && label.isNotEmpty) {
      return label;
    }
    return kind == ExploreTileKind.product ? 'View product' : 'Shop Now';
  }

  String? get overlayText => offer ?? subtitle;

  String? get headerMeta {
    if (isSponsored) {
      final dist = distance;
      if (dist == null || dist.isEmpty) {
        return 'Ad';
      }
      return 'Ad · $dist';
    }

    final parts = <String>[
      if (distance != null && distance!.isNotEmpty) distance!,
      if (rating != null) rating!.toStringAsFixed(1),
    ];
    if (parts.isEmpty) {
      return null;
    }
    return parts.join(' · ');
  }
}
