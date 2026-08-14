import 'package:flutter/material.dart';

enum SearchResultBadgeType {
  exactMatch,
  topRatedSeller,
}

class SearchFilterChipData {
  const SearchFilterChipData({
    required this.id,
    required this.label,
  });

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
