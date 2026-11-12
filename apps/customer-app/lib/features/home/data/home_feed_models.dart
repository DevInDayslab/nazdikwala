import 'package:flutter/material.dart';

class HomeSponsoredBannerData {
  const HomeSponsoredBannerData({
    required this.badgeLabel,
    required this.headline,
    this.subtitle,
    this.ctaLabel,
    this.promoCode,
    this.etaLabel,
    this.adId,
    this.vendorId,
    this.productId,
    this.imageUrl,
    this.onTap,
    this.backgroundStart = const Color(0xFF1A1F3D),
    this.backgroundEnd = const Color(0xFF171A33),
    this.accentColor = const Color(0xFFF26522),
  });

  final String badgeLabel;
  final String headline;
  final String? subtitle;
  final String? ctaLabel;
  final String? promoCode;
  final String? etaLabel;
  final String? adId;
  final String? vendorId;
  final String? productId;
  final String? imageUrl;
  final VoidCallback? onTap;
  final Color backgroundStart;
  final Color backgroundEnd;
  final Color accentColor;
}

class HomeSellerItem {
  const HomeSellerItem({
    required this.name,
    required this.category,
    required this.distance,
    required this.rating,
    required this.imageColor,
    required this.placeholderIcon,
    this.shopId,
    this.imageUrl,
    this.badgeLabel,
    this.offerLabel,
  });

  final String name;
  final String category;
  final String distance;
  final double rating;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? shopId;
  final String? imageUrl;
  final String? badgeLabel;
  final String? offerLabel;
}

class HomeProductItem {
  const HomeProductItem({
    required this.id,
    required this.name,
    required this.originalPrice,
    required this.salePrice,
    required this.discountPercent,
    required this.imageColor,
    required this.placeholderIcon,
    this.shortName,
    this.imageUrl,
    this.shopId,
  });

  final String id;
  final String name;
  final String? shortName;
  final String originalPrice;
  final String salePrice;
  final int discountPercent;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? shopId;

  String get cardLabel => shortName ?? name;
}
