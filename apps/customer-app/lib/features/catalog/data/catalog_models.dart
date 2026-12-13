class CatalogSection {
  const CatalogSection({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory CatalogSection.fromJson(Map<String, dynamic> json) {
    return CatalogSection(
      id: json['id'] as String,
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? imageUrl;
  final int sortOrder;
}

class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.vendorId,
    required this.name,
    this.catalogSectionId,
    this.catalogSectionName,
    this.subtitle,
    this.imageUrl,
    this.galleryImageUrls = const [],
    this.priceMinor = 0,
    this.mrpMinor = 0,
    this.discountPercent = 0,
    this.quantityLabel,
    this.isAvailable = true,
    this.isVeg,
    this.rating = 0,
    this.reviewCount = 0,
    this.stockQuantity,
    this.stockLeft,
    this.supportsPickup = true,
    this.supportsDelivery = true,
    this.deliveryFeeMinor = 0,
  });

  factory CatalogProduct.fromJson(Map<String, dynamic> json) {
    return CatalogProduct(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      catalogSectionId: json['catalogSectionId'] as String?,
      catalogSectionName: json['catalogSectionName'] as String?,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String?,
      imageUrl: json['imageUrl'] as String?,
      galleryImageUrls: (json['galleryImageUrls'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      priceMinor: json['priceMinor'] as int? ?? 0,
      mrpMinor: json['mrpMinor'] as int? ?? 0,
      discountPercent: json['discountPercent'] as int? ?? 0,
      quantityLabel: json['quantityLabel'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
      isVeg: json['isVeg'] as bool?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      stockQuantity: json['stockQuantity'] as int?,
      stockLeft: json['stockLeft'] as int?,
      supportsPickup: json['supportsPickup'] as bool? ?? true,
      supportsDelivery: json['supportsDelivery'] as bool? ?? true,
      deliveryFeeMinor: json['deliveryFeeMinor'] as int? ?? 0,
    );
  }

  final String id;
  final String vendorId;
  final String? catalogSectionId;
  final String? catalogSectionName;
  final String name;
  final String? subtitle;
  final String? imageUrl;
  final List<String> galleryImageUrls;
  final int priceMinor;
  final int mrpMinor;
  final int discountPercent;
  final String? quantityLabel;
  final bool isAvailable;
  final bool? isVeg;
  final double rating;
  final int reviewCount;
  final int? stockQuantity;
  final int? stockLeft;
  final bool supportsPickup;
  final bool supportsDelivery;
  final int deliveryFeeMinor;
}

class CatalogServiceItem {
  const CatalogServiceItem({
    required this.id,
    required this.vendorId,
    required this.name,
    this.catalogSectionId,
    this.description,
    this.priceMinor = 0,
    this.durationMinutes,
    this.imageUrl,
    this.isAvailable = true,
    this.sortOrder = 0,
  });

  factory CatalogServiceItem.fromJson(Map<String, dynamic> json) {
    return CatalogServiceItem(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      catalogSectionId: json['catalogSectionId'] as String?,
      name: json['name'] as String,
      description: json['description'] as String?,
      priceMinor: json['priceMinor'] as int? ?? 0,
      durationMinutes: json['durationMinutes'] as int?,
      imageUrl: json['imageUrl'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }

  final String id;
  final String vendorId;
  final String? catalogSectionId;
  final String name;
  final String? description;
  final int priceMinor;
  final int? durationMinutes;
  final String? imageUrl;
  final bool isAvailable;
  final int sortOrder;
}

class CatalogSectionGroup {
  const CatalogSectionGroup({
    required this.section,
    this.products = const [],
    this.services = const [],
  });

  factory CatalogSectionGroup.fromProductsJson(Map<String, dynamic> json) {
    return CatalogSectionGroup(
      section: CatalogSection.fromJson(json),
      products: (json['products'] as List<dynamic>? ?? [])
          .map((item) => CatalogProduct.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  factory CatalogSectionGroup.fromServicesJson(Map<String, dynamic> json) {
    return CatalogSectionGroup(
      section: CatalogSection.fromJson(json),
      services: (json['services'] as List<dynamic>? ?? [])
          .map(
            (item) => CatalogServiceItem.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  final CatalogSection section;
  final List<CatalogProduct> products;
  final List<CatalogServiceItem> services;
}

class VendorStorefront {
  const VendorStorefront({
    required this.vendorKind,
    required this.sections,
    this.freeDeliveryMinMinor = 14900,
    this.showVegFilter = false,
  });

  factory VendorStorefront.fromJson(Map<String, dynamic> json) {
    return VendorStorefront(
      vendorKind: json['vendorKind'] as String? ?? 'SHOP',
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map((item) => CatalogSection.fromJson(item as Map<String, dynamic>))
          .toList(),
      freeDeliveryMinMinor: json['freeDeliveryMinMinor'] as int? ?? 14900,
      showVegFilter: json['showVegFilter'] as bool? ?? false,
    );
  }

  final String vendorKind;
  final List<CatalogSection> sections;
  final int freeDeliveryMinMinor;
  final bool showVegFilter;
}

class VendorCatalogue {
  const VendorCatalogue({
    this.sections = const [],
    this.unsectionedProducts = const [],
    this.products = const [],
    this.nextCursor,
    this.total = 0,
  });

  factory VendorCatalogue.fromJson(Map<String, dynamic> json) {
    return VendorCatalogue(
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map(
            (item) => CatalogSectionGroup.fromProductsJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      unsectionedProducts: (json['unsectionedProducts'] as List<dynamic>? ?? [])
          .map((item) => CatalogProduct.fromJson(item as Map<String, dynamic>))
          .toList(),
      products: (json['products'] as List<dynamic>? ?? [])
          .map((item) => CatalogProduct.fromJson(item as Map<String, dynamic>))
          .toList(),
      nextCursor: json['nextCursor'] as String?,
      total: json['total'] as int? ?? 0,
    );
  }

  final List<CatalogSectionGroup> sections;
  final List<CatalogProduct> unsectionedProducts;
  final List<CatalogProduct> products;
  final String? nextCursor;
  final int total;

  List<CatalogProduct> get allProducts {
    if (products.isNotEmpty) return products;
    return [
      ...sections.expand((group) => group.products),
      ...unsectionedProducts,
    ];
  }
}

class VendorServiceCatalogue {
  const VendorServiceCatalogue({
    this.sections = const [],
    this.unsectionedServices = const [],
    this.services = const [],
    this.nextCursor,
    this.total = 0,
  });

  factory VendorServiceCatalogue.fromJson(Map<String, dynamic> json) {
    return VendorServiceCatalogue(
      sections: (json['sections'] as List<dynamic>? ?? [])
          .map(
            (item) => CatalogSectionGroup.fromServicesJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList(),
      unsectionedServices: (json['unsectionedServices'] as List<dynamic>? ?? [])
          .map(
            (item) => CatalogServiceItem.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      services: (json['services'] as List<dynamic>? ?? [])
          .map(
            (item) => CatalogServiceItem.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      nextCursor: json['nextCursor'] as String?,
      total: json['total'] as int? ?? 0,
    );
  }

  final List<CatalogSectionGroup> sections;
  final List<CatalogServiceItem> unsectionedServices;
  final List<CatalogServiceItem> services;
  final String? nextCursor;
  final int total;

  List<CatalogServiceItem> get allServices {
    if (services.isNotEmpty) return services;
    return [
      ...sections.expand((group) => group.services),
      ...unsectionedServices,
    ];
  }
}

class NearbySkuSellerEntry {
  const NearbySkuSellerEntry({
    required this.productId,
    required this.vendorId,
    required this.vendorName,
    required this.priceMinor,
    required this.distanceMeters,
    this.mrpMinor,
  });

  factory NearbySkuSellerEntry.fromJson(Map<String, dynamic> json) {
    return NearbySkuSellerEntry(
      productId: json['productId'] as String? ?? '',
      vendorId: json['vendorId'] as String? ?? '',
      vendorName: json['vendorName'] as String? ?? '',
      priceMinor: json['priceMinor'] as int? ?? 0,
      mrpMinor: json['mrpMinor'] as int?,
      distanceMeters: json['distanceMeters'] as int? ?? 0,
    );
  }

  final String productId;
  final String vendorId;
  final String vendorName;
  final int priceMinor;
  final int? mrpMinor;
  final int distanceMeters;
}

class ProductPriceHistoryEntry {
  const ProductPriceHistoryEntry({
    required this.priceMinor,
    required this.mrpMinor,
    required this.effectiveFrom,
    this.effectiveTo,
  });

  factory ProductPriceHistoryEntry.fromJson(Map<String, dynamic> json) {
    return ProductPriceHistoryEntry(
      priceMinor: json['priceMinor'] as int? ?? 0,
      mrpMinor: json['mrpMinor'] as int? ?? 0,
      effectiveFrom: json['effectiveFrom'] as String,
      effectiveTo: json['effectiveTo'] as String?,
    );
  }

  final int priceMinor;
  final int mrpMinor;
  final String effectiveFrom;
  final String? effectiveTo;
}

class ProductDetailResponse extends CatalogProduct {
  const ProductDetailResponse({
    required super.id,
    required super.vendorId,
    required super.name,
    super.catalogSectionId,
    super.catalogSectionName,
    super.subtitle,
    super.imageUrl,
    super.priceMinor,
    super.mrpMinor,
    super.discountPercent,
    super.quantityLabel,
    super.isAvailable,
    super.isVeg,
    super.rating,
    super.reviewCount,
    super.stockQuantity,
    super.stockLeft,
    super.supportsPickup,
    super.supportsDelivery,
    super.deliveryFeeMinor,
    this.description,
    super.galleryImageUrls,
    this.returnPolicyLabel,
    this.information,
    this.highlights = const [],
    this.priceHistory = const [],
    this.nearbySellers = const [],
    this.seller,
    this.fulfillmentOptions = const [],
    this.shortCode,
  });

  factory ProductDetailResponse.fromJson(Map<String, dynamic> json) {
    return ProductDetailResponse(
      id: json['id'] as String,
      vendorId: json['vendorId'] as String,
      catalogSectionId: json['catalogSectionId'] as String?,
      catalogSectionName: json['catalogSectionName'] as String?,
      name: json['name'] as String,
      subtitle: json['subtitle'] as String?,
      imageUrl: json['imageUrl'] as String?,
      priceMinor: json['priceMinor'] as int? ?? 0,
      mrpMinor: json['mrpMinor'] as int? ?? 0,
      discountPercent: json['discountPercent'] as int? ?? 0,
      quantityLabel: json['quantityLabel'] as String?,
      isAvailable: json['isAvailable'] as bool? ?? true,
      isVeg: json['isVeg'] as bool?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      reviewCount: json['reviewCount'] as int? ?? 0,
      stockQuantity: json['stockQuantity'] as int?,
      stockLeft: json['stockLeft'] as int?,
      supportsPickup: json['supportsPickup'] as bool? ?? true,
      supportsDelivery: json['supportsDelivery'] as bool? ?? true,
      deliveryFeeMinor: json['deliveryFeeMinor'] as int? ?? 0,
      description: json['description'] as String?,
      galleryImageUrls: (json['galleryImageUrls'] as List<dynamic>? ?? [])
          .map((item) => item as String)
          .toList(),
      returnPolicyLabel: json['returnPolicyLabel'] as String?,
      information: json['information'] as String?,
      highlights: (json['highlights'] as List<dynamic>? ?? [])
          .map(
            (item) => MapEntry(
              (item as Map<String, dynamic>)['label'] as String,
              item['value'] as String,
            ),
          )
          .toList(),
      priceHistory: (json['priceHistory'] as List<dynamic>? ?? [])
          .map(
            (item) =>
                ProductPriceHistoryEntry.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      nearbySellers: (json['nearbySellers'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map(
            (item) =>
                NearbySkuSellerEntry.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
      shortCode: json['shortCode'] as String?,
      seller: json['seller'] as Map<String, dynamic>?,
      fulfillmentOptions: (json['fulfillmentOptions'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>(),
    );
  }

  final String? shortCode;
  final String? description;
  final String? returnPolicyLabel;
  final String? information;
  final List<MapEntry<String, String>> highlights;
  final List<ProductPriceHistoryEntry> priceHistory;
  final List<NearbySkuSellerEntry> nearbySellers;
  final Map<String, dynamic>? seller;
  final List<Map<String, dynamic>> fulfillmentOptions;
}
