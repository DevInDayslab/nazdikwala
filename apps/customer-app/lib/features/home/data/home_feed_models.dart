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
    this.designColor,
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

  /// Set when [imageUrl] is a finished banner: it is shown as it is, on this.
  final Color? designColor;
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
    this.rating = 0,
  });

  final String id;
  final String name;
  final String? shortName;

  /// 0 when the product has no reviews yet.
  final double rating;
  final String originalPrice;
  final String salePrice;
  final int discountPercent;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? shopId;

  String get cardLabel => shortName ?? name;
}

/// A brand shown in "Shop by Brands". [logoAsset] is a bundled single-colour
/// mark, painted in the brand's own [color]; [logoUrl] comes from the backend once it has a
/// brands endpoint; otherwise the logo is looked up by [domain].
class HomeBrand {
  const HomeBrand({
    required this.name,
    required this.domain,
    this.logoUrl,
    this.logoAsset,
    this.color,
  });

  final String name;
  final String domain;
  final Color? color;
  final String? logoUrl;
  final String? logoAsset;

  String get resolvedLogoUrl =>
      logoUrl ?? 'https://www.google.com/s2/favicons?domain=$domain&sz=128';
}
