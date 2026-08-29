import 'package:flutter/material.dart';

enum SearchResultBadgeType {
  exactMatch,
  topRatedSeller,
  nearby,
  bestseller,
}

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
    this.offer,
    this.ctaLabel,
    this.rating,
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
  final String? offer;
  final String? ctaLabel;
  final double? rating;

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
