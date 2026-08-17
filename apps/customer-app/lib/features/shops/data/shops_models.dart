import 'package:flutter/material.dart';

class ShopItem {
  const ShopItem({
    required this.id,
    required this.name,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
    this.coverImageUrl,
    this.offer,
    this.category,
    this.rating,
    this.reviewCount,
    this.distance,
    this.isOpen,
    this.openTill,
    this.isVerified = false,
    this.isSponsored = false,
  });

  final String id;
  final String name;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? coverImageUrl;
  final String? offer;
  final String? category;
  final double? rating;
  final String? reviewCount;
  final String? distance;
  final bool? isOpen;
  final String? openTill;
  final bool isVerified;
  final bool isSponsored;
}

class ShopHighlight {
  const ShopHighlight({
    required this.label,
    required this.imageColor,
    this.imageUrl,
    this.placeholderIcon,
  });

  final String label;
  final Color imageColor;
  final String? imageUrl;
  final IconData? placeholderIcon;
}

class ShopProductPreview {
  const ShopProductPreview({
    required this.id,
    required this.name,
    required this.price,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String price;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}

class ShopDetail {
  const ShopDetail({
    required this.shop,
    required this.highlights,
    required this.products,
    this.about,
  });

  final ShopItem shop;
  final List<ShopHighlight> highlights;
  final List<ShopProductPreview> products;
  final String? about;
}

enum ShopsFilterType {
  nearby,
  topRated,
  favorites,
  deals,
}

enum ShopsQuickFilterType {
  quickFilters,
  openNow,
  underOneKm,
}

enum ShopDetailTab {
  about,
  products,
  reviews,
}
