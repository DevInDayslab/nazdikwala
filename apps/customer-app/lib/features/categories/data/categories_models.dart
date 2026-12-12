import 'package:flutter/material.dart';

class CategoryTileData {
  const CategoryTileData({
    required this.id,
    required this.label,
    required this.backgroundColor,
    required this.placeholderIcon,
    this.imageUrl,
    this.route,
    this.shopId,
    this.comingSoon,
    this.categorySlug,
    this.lateNight = false,
  });

  final String id;
  final String label;
  final Color backgroundColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? route;
  final String? shopId;
  final String? comingSoon;
  final String? categorySlug;
  final bool lateNight;
}

class CategorySectionData {
  const CategorySectionData({
    required this.id,
    required this.title,
    required this.items,
  });

  final String id;
  final String title;
  final List<CategoryTileData> items;
}

class CategorySpotlightStore {
  const CategorySpotlightStore({
    required this.id,
    required this.title,
    required this.backgroundColor,
    required this.placeholderIcon,
    this.imageUrl,
    this.shopId,
    this.route,
    this.comingSoon,
    this.category,
    this.distance,
    this.rating,
    this.isOpen,
    this.offer,
  });

  final String id;
  final String title;
  final Color backgroundColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? shopId;
  final String? route;
  final String? comingSoon;
  final String? category;
  final String? distance;
  final double? rating;
  final bool? isOpen;
  final String? offer;
}

class CategoryChipData {
  const CategoryChipData({required this.sectionId, required this.label});

  final String sectionId;
  final String label;
}
