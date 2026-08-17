import 'package:flutter/material.dart';

class HomeSponsoredBannerData {
  const HomeSponsoredBannerData({
    required this.badgeLabel,
    required this.headline,
    this.subtitle,
    this.ctaLabel,
    this.promoCode,
  });

  final String badgeLabel;
  final String headline;
  final String? subtitle;
  final String? ctaLabel;
  final String? promoCode;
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
    required this.id,
    required this.name,
    required this.originalPrice,
    required this.salePrice,
    required this.discountPercent,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String originalPrice;
  final String salePrice;
  final int discountPercent;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}

class HomeBrandItem {
  const HomeBrandItem({
    required this.name,
    required this.accentColor,
  });

  final String name;
  final Color accentColor;
}

class HomeQuickAction {
  const HomeQuickAction({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onTap;
}
