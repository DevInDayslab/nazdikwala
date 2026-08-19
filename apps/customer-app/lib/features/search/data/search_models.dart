import 'package:flutter/material.dart';

enum SearchResultBadgeType { exactMatch, topRatedSeller }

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
    this.imageUrl,
    this.productId,
    this.shopId,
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
  final String? imageUrl;
  final String? productId;
  final String? shopId;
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
