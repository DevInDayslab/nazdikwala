import 'package:flutter/material.dart';

enum ProductFulfillmentType {
  pickup,
  delivery,
}

class ProductSellerInfo {
  const ProductSellerInfo({
    required this.shopId,
    required this.name,
    required this.rating,
    required this.distance,
    this.imageUrl,
    required this.imageColor,
    required this.placeholderIcon,
  });

  final String shopId;
  final String name;
  final double rating;
  final String distance;
  final String? imageUrl;
  final Color imageColor;
  final IconData placeholderIcon;
}

class ProductFulfillmentOption {
  const ProductFulfillmentOption({
    required this.type,
    required this.title,
    required this.subtitle,
  });

  final ProductFulfillmentType type;
  final String title;
  final String subtitle;
}

class ProductDetail {
  const ProductDetail({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.breadcrumbs,
    required this.imageColor,
    required this.placeholderIcon,
    required this.mrp,
    required this.salePrice,
    required this.discountPercent,
    required this.savingsLabel,
    required this.rating,
    required this.reviewCount,
    required this.seller,
    required this.fulfillmentOptions,
    required this.galleryImageUrls,
    this.imageUrl,
    this.badgeLabel,
    this.isVerified = true,
    this.dealDuration,
  });

  final String id;
  final String name;
  final String subtitle;
  final List<String> breadcrumbs;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final List<String> galleryImageUrls;
  final String? badgeLabel;
  final bool isVerified;
  final String mrp;
  final String salePrice;
  final int discountPercent;
  final String savingsLabel;
  final double rating;
  final int reviewCount;
  final Duration? dealDuration;
  final ProductSellerInfo seller;
  final List<ProductFulfillmentOption> fulfillmentOptions;
}
