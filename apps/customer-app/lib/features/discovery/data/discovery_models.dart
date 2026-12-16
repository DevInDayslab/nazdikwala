import '../../../core/location/geo_distance.dart';

class DiscoveryCategory {
  const DiscoveryCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.vendorKind,
    this.description,
    this.icon,
    this.imageUrl,
  });

  factory DiscoveryCategory.fromJson(Map<String, dynamic> json) {
    return DiscoveryCategory(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      vendorKind: json['vendorKind'] as String? ?? 'SHOP',
      description: json['description'] as String?,
      icon: json['icon'] as String?,
      imageUrl: json['imageUrl'] as String?,
    );
  }

  final String id;
  final String name;
  final String slug;
  final String vendorKind;
  final String? description;
  final String? icon;
  final String? imageUrl;
}

class DiscoveryVendor {
  const DiscoveryVendor({
    required this.id,
    required this.name,
    this.category,
    this.vendorKind,
    this.offer,
    this.rating = 0,
    this.reviewCount = 0,
    this.distance,
    this.distanceMeters,
    this.isOpen = false,
    this.operationalStatus,
    this.openTill,
    this.opensAt,
    this.isLateNight = false,
    this.isVerified = false,
    this.isSponsored = false,
    this.isFavorite = false,
    this.locality,
    this.nazdikwalaId,
    this.supportsDelivery = true,
    this.supportsBooking = false,
    this.deliveryFeeMinor = 0,
    this.supportsFastDelivery = false,
    this.fastDeliverySurchargeMinor = 0,
    this.completedOrdersCount = 0,
    this.imageUrl,
    this.coverImageUrl,
    this.coverMedia = const [],
    this.about,
    this.address,
    this.city,
    this.description,
    this.matchLabel,
    this.matchedProduct,
    this.phone,
    this.latitude,
    this.longitude,
  });

  factory DiscoveryVendor.fromJson(Map<String, dynamic> json) {
    final matchedProductJson =
        json['matchedProduct'] as Map<String, dynamic>? ??
        json['product'] as Map<String, dynamic>?;

    return DiscoveryVendor(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String?,
      vendorKind: json['vendorKind'] as String?,
      offer: json['offer'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      // Built here, not taken from the server, so every screen reads alike.
      distance: json['distanceMeters'] is num
          ? formatDistanceMeters((json['distanceMeters'] as num).toDouble())
          : json['distance'] as String?,
      distanceMeters: (json['distanceMeters'] as num?)?.round(),
      isOpen: json['isOpen'] as bool? ?? false,
      operationalStatus: json['operationalStatus'] as String?,
      openTill: json['openTill'] as String?,
      opensAt: json['opensAt'] as String?,
      isLateNight: json['isLateNight'] as bool? ?? false,
      isVerified: json['isVerified'] as bool? ?? false,
      isSponsored: json['isSponsored'] as bool? ?? false,
      isFavorite: json['isFavorite'] as bool? ?? false,
      locality: json['locality'] as String?,
      nazdikwalaId: json['nazdikwalaId'] as String?,
      supportsDelivery: json['supportsDelivery'] as bool? ?? false,
      supportsBooking: json['supportsBooking'] as bool? ?? false,
      deliveryFeeMinor: json['deliveryFeeMinor'] as int? ?? 0,
      supportsFastDelivery: json['supportsFastDelivery'] as bool? ?? false,
      fastDeliverySurchargeMinor:
          json['fastDeliverySurchargeMinor'] as int? ?? 0,
      completedOrdersCount: json['completedOrdersCount'] as int? ?? 0,
      imageUrl: json['imageUrl'] as String?,
      coverImageUrl: json['coverImageUrl'] as String?,
      coverMedia: [
        for (final item in json['coverMedia'] as List<dynamic>? ?? const [])
          if (item is Map<String, dynamic> && item['url'] is String)
            CoverMedia(
              url: item['url'] as String,
              isVideo: item['type'] == 'VIDEO',
            ),
      ],
      about: json['about'] as String?,
      address: json['address'] as String?,
      city: json['city'] as String?,
      description: json['description'] as String?,
      matchLabel: json['matchLabel'] as String?,
      matchedProduct: matchedProductJson == null
          ? null
          : DiscoveryProduct.fromJson({
              ...matchedProductJson,
              'vendorId':
                  matchedProductJson['vendorId'] as String? ??
                  json['id'] as String,
            }),
      phone: json['phone'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  final String id;
  final String name;
  final String? category;
  final String? vendorKind;
  final String? offer;
  final double rating;
  final int reviewCount;
  final String? distance;
  final int? distanceMeters;
  final bool isOpen;
  final String? operationalStatus;
  final String? openTill;
  final String? opensAt;
  final bool isLateNight;
  final bool isVerified;
  final bool isSponsored;
  final bool isFavorite;
  final String? locality;
  final String? nazdikwalaId;
  final bool supportsDelivery;
  final bool supportsBooking;
  final int deliveryFeeMinor;
  final bool supportsFastDelivery;
  final int fastDeliverySurchargeMinor;
  final int completedOrdersCount;
  final String? imageUrl;
  final String? coverImageUrl;
  final List<CoverMedia> coverMedia;
  final String? about;
  final String? address;
  final String? city;
  final String? description;
  final String? matchLabel;
  final DiscoveryProduct? matchedProduct;
  final String? phone;
  final double? latitude;
  final double? longitude;
}

class DiscoveryProduct {
  const DiscoveryProduct({
    required this.id,
    required this.vendorId,
    required this.name,
    this.subtitle,
    this.imageUrl,
    this.priceMinor = 0,
    this.mrpMinor = 0,
    this.discountPercent = 0,
    this.isAvailable = true,
    this.rating = 0,
    this.reviewCount = 0,
    this.createdAt,
  });

  factory DiscoveryProduct.fromJson(Map<String, dynamic> json) {
    return DiscoveryProduct(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String?,
      imageUrl: json['imageUrl'] as String?,
      priceMinor: (json['priceMinor'] as num?)?.toInt() ?? 0,
      mrpMinor: (json['mrpMinor'] as num?)?.toInt() ?? 0,
      discountPercent: (json['discountPercent'] as num?)?.toInt() ?? 0,
      isAvailable: json['isAvailable'] as bool? ?? true,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    );
  }

  final String id;
  final String vendorId;
  final String name;
  final String? subtitle;
  final String? imageUrl;
  final int priceMinor;
  final int mrpMinor;
  final int discountPercent;
  final bool isAvailable;
  final double rating;
  final int reviewCount;
  final DateTime? createdAt;
}

class DiscoveryResult {
  const DiscoveryResult({
    this.sponsored = const [],
    this.vendors = const [],
    this.products = const [],
    this.nextCursor,
    this.total = 0,
  });

  factory DiscoveryResult.fromJson(Map<String, dynamic> json) {
    return DiscoveryResult(
      sponsored: (json['sponsored'] as List<dynamic>? ?? [])
          .map((item) => DiscoveryVendor.fromJson(item as Map<String, dynamic>))
          .toList(),
      vendors: (json['vendors'] as List<dynamic>? ?? [])
          .map((item) => DiscoveryVendor.fromJson(item as Map<String, dynamic>))
          .toList(),
      products: _parseProductHits(json['products']),
      nextCursor: json['nextCursor'] as String?,
      total: json['total'] as int? ?? 0,
    );
  }

  final List<DiscoveryVendor> sponsored;
  final List<DiscoveryVendor> vendors;
  final List<SearchProductHit> products;
  final String? nextCursor;
  final int total;

  bool get hasMoreShops => total > vendors.length;
}

class SearchResult {
  const SearchResult({
    this.products = const [],
    this.vendors = const [],
    this.total = 0,
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final products = _parseProductHits(json['products']);
    final vendors = (json['vendors'] as List<dynamic>? ?? [])
        .map((item) => DiscoveryVendor.fromJson(item as Map<String, dynamic>))
        .toList();

    return SearchResult(
      products: products,
      vendors: vendors,
      total: json['total'] as int? ?? vendors.length,
    );
  }

  factory SearchResult.fromDiscovery(DiscoveryResult result) {
    return SearchResult(
      products: result.products,
      // Preserve backend order; labels come from isSponsored/matchLabel.
      vendors: result.vendors,
      total: result.total,
    );
  }

  final List<SearchProductHit> products;
  final List<DiscoveryVendor> vendors;
  final int total;

  bool get hasMoreShops => total > vendors.length;
}

List<SearchProductHit> _parseProductHits(dynamic raw) {
  return (raw as List<dynamic>? ?? [])
      .whereType<Map>()
      .map((item) {
        final map = Map<String, dynamic>.from(item);
        final productJson = map['product'];
        final vendorJson = map['vendor'];
        if (productJson is! Map || vendorJson is! Map) {
          return null;
        }
        return SearchProductHit(
          product: DiscoveryProduct.fromJson(
            Map<String, dynamic>.from(productJson),
          ),
          vendor: DiscoveryVendor.fromJson(
            Map<String, dynamic>.from(vendorJson),
          ),
        );
      })
      .whereType<SearchProductHit>()
      .toList();
}

class SearchProductHit {
  const SearchProductHit({required this.product, required this.vendor});

  final DiscoveryProduct product;
  final DiscoveryVendor vendor;
}

class DiscoveryQuery {
  const DiscoveryQuery({
    required this.lat,
    required this.lng,
    this.radiusMeters = 5000,
    this.query,
    this.category,
    this.vendorKind,
    this.openNow,
    this.lateNight,
    this.minRating,
    this.sortBy,
    this.surface,
    this.limit = 100,
    this.cursor,
  });

  final double lat;
  final double lng;
  final int radiusMeters;
  final String? query;
  final String? category;
  final String? vendorKind;
  final bool? openNow;
  final bool? lateNight;
  final double? minRating;
  final String? sortBy;
  final String? surface;
  final int limit;
  final String? cursor;

  Map<String, dynamic> toQueryParameters() {
    return {
      'lat': lat,
      'lng': lng,
      'radiusMeters': radiusMeters,
      if (query != null && query!.isNotEmpty) 'query': query,
      if (category != null && category!.isNotEmpty) 'category': category,
      if (vendorKind != null) 'vendorKind': vendorKind,
      if (openNow == true) 'openNow': true,
      if (lateNight == true) 'lateNight': true,
      if (minRating != null) 'minRating': minRating,
      if (sortBy != null) 'sortBy': sortBy,
      if (surface != null && surface!.isNotEmpty) 'surface': surface,
      'limit': limit,
      if (cursor != null) 'cursor': cursor,
    };
  }
}

class DiscoveryTrendingTag {
  const DiscoveryTrendingTag({required this.label, required this.query});

  factory DiscoveryTrendingTag.fromJson(Map<String, dynamic> json) {
    return DiscoveryTrendingTag(
      label: json['label'] as String? ?? '',
      query: json['query'] as String? ?? '',
    );
  }

  final String label;
  final String query;
}

/// One photo or video in a shop's background gallery.
class CoverMedia {
  const CoverMedia({required this.url, this.isVideo = false});

  final String url;
  final bool isVideo;
}
