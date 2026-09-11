import 'package:flutter/material.dart';

enum ShopsFilterType { nearby, topRated, favorites, deals }

enum ShopsQuickFilterType {
  quickFilters,
  openNow,
  underOneKm,
  lateNight,
  ratingAbove4,
}

enum ShopFulfillmentMode { visit, delivery }

enum ShopReportReason {
  fraud,
  fakeListing,
  poorService,
  wrongItems,
  harassment,
  other,
}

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
    this.opensAt,
    this.isVerified = false,
    this.isSponsored = false,
    this.locality,
    this.nazdikwalaId,
    this.supportsDelivery = true,
    this.supportsBooking = false,
    this.completedOrdersCount,
    this.phone,
    this.latitude,
    this.longitude,
    this.address,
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
  final String? opensAt;
  final bool isVerified;
  final bool isSponsored;
  final String? locality;
  final String? nazdikwalaId;
  final bool supportsDelivery;
  final bool supportsBooking;
  final int? completedOrdersCount;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final String? address;

  bool get isRestaurant =>
      (category ?? '').toLowerCase().contains('restaurant') ||
      (category ?? '').toLowerCase().contains('food');

  String get hoursRange {
    final start = opensAt ?? '10:00 AM';
    final end = openTill ?? '10:00 PM';
    return '$start – $end';
  }

  String get statusLabel =>
      isOpen == true ? 'Open now' : 'Closed at the moment';

  String get reopenLabel => 'Opens at ${opensAt ?? '10:00 AM'}';

  String get hoursLabel {
    if (isOpen == true) {
      return 'Open now • $hoursRange';
    }
    return '$statusLabel • $reopenLabel';
  }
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

class ShopOffer {
  const ShopOffer({required this.title, required this.subtitle});

  final String title;
  final String subtitle;
}

class ShopReviewPreview {
  const ShopReviewPreview({
    required this.initials,
    required this.rating,
    required this.backgroundColor,
  });

  final String initials;
  final double rating;
  final Color backgroundColor;
}

class ShopDetail {
  const ShopDetail({
    required this.shop,
    required this.highlights,
    required this.products,
    required this.offers,
    required this.reviews,
    this.about,
    this.reviewHighlight,
    this.catalogueCount,
  });

  final ShopItem shop;
  final List<ShopHighlight> highlights;
  final List<ShopProductPreview> products;
  final List<ShopOffer> offers;
  final List<ShopReviewPreview> reviews;
  final String? about;
  final String? reviewHighlight;
  final int? catalogueCount;

  int get itemCount => catalogueCount ?? products.length;
}
