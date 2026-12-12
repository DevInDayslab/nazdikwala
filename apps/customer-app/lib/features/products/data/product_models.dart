import 'package:flutter/material.dart';

enum ProductFulfillmentType { pickup, delivery }

class ProductSellerInfo {
  const ProductSellerInfo({
    required this.shopId,
    required this.name,
    required this.rating,
    required this.distance,
    this.imageUrl,
    required this.imageColor,
    required this.placeholderIcon,
    this.latitude,
    this.longitude,
    this.address,
    this.locality,
  });

  final String shopId;
  final String name;
  final double rating;
  final String distance;
  final String? imageUrl;
  final Color imageColor;
  final IconData placeholderIcon;
  final double? latitude;
  final double? longitude;
  final String? address;
  final String? locality;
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

class ProductSpec {
  const ProductSpec({required this.label, required this.value});

  final String label;
  final String value;
}

class ProductPriceHistoryPoint {
  const ProductPriceHistoryPoint({
    required this.priceMinor,
    required this.effectiveFrom,
    this.mrpMinor,
    this.effectiveTo,
  });

  final int priceMinor;
  final int? mrpMinor;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;

  String get priceLabel => '₹${(priceMinor / 100).round()}';

  String get mrpLabel {
    final mrp = mrpMinor;
    if (mrp == null || mrp <= 0) return '';
    return '₹${(mrp / 100).round()}';
  }
}

class NearbySkuSeller {
  const NearbySkuSeller({
    required this.productId,
    required this.vendorId,
    required this.vendorName,
    required this.priceMinor,
    required this.distanceMeters,
    this.mrpMinor,
  });

  final String productId;
  final String vendorId;
  final String vendorName;
  final int priceMinor;
  final int distanceMeters;
  final int? mrpMinor;

  String get priceLabel => '₹${(priceMinor / 100).round()}';

  String get distanceLabel {
    if (distanceMeters < 1000) return '$distanceMeters m';
    return '${(distanceMeters / 1000).toStringAsFixed(1)} km';
  }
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
    this.quantityLabel,
    this.highlights = const [],
    this.information,
    this.returnPolicyLabel = '7-day replacement',
    this.isAvailable = true,
    this.priceHistory = const [],
    this.nearbySellers = const [],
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
  final String? quantityLabel;
  final List<ProductSpec> highlights;
  final String? information;
  final String returnPolicyLabel;
  final bool isAvailable;
  final List<ProductPriceHistoryPoint> priceHistory;
  final List<NearbySkuSeller> nearbySellers;

  List<String> get galleryImages {
    if (galleryImageUrls.isNotEmpty) return galleryImageUrls;
    final url = imageUrl;
    if (url != null && url.isNotEmpty) return [url];
    return const [];
  }

  String get netQuantityDisplay {
    final label = quantityLabel?.trim();
    if (label != null && label.isNotEmpty) {
      return label.toLowerCase().startsWith('net')
          ? label
          : 'Net quantity: $label';
    }
    final fallback = subtitle.trim();
    return fallback.isEmpty ? '' : 'Net quantity: $fallback';
  }

  String get reviewCountLabel {
    if (reviewCount >= 1000) {
      final value = reviewCount / 1000;
      final text = value >= 10 || value == value.roundToDouble()
          ? value.round().toString()
          : value.toStringAsFixed(1);
      return '${text}k';
    }
    return reviewCount.toString();
  }

  bool get hasDelivery => fulfillmentOptions.any(
    (option) => option.type == ProductFulfillmentType.delivery,
  );

  ProductFulfillmentOption? optionFor(ProductFulfillmentType type) {
    for (final option in fulfillmentOptions) {
      if (option.type == type) return option;
    }
    return null;
  }
}
