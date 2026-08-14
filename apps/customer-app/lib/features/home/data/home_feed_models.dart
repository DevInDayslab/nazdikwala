import 'package:flutter/material.dart';

class HomeSponsoredBannerData {
  const HomeSponsoredBannerData({
    required this.badgeLabel,
    required this.headline,
  });

  final String badgeLabel;
  final String headline;
}

class HomeSellerItem {
  const HomeSellerItem({
    required this.name,
    required this.category,
    required this.distance,
    required this.rating,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String name;
  final String category;
  final String distance;
  final double rating;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}

class HomeProductItem {
  const HomeProductItem({
    required this.name,
    required this.originalPrice,
    required this.salePrice,
    required this.discountPercent,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String name;
  final String originalPrice;
  final String salePrice;
  final int discountPercent;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}
