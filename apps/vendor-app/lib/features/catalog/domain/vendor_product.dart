import '../../../core/network/api_url_resolver.dart';
import '../domain/catalog_item.dart';

class VendorProduct {
  const VendorProduct({
    required this.id,
    required this.name,
    this.subtitle,
    this.description,
    this.imageUrl,
    this.galleryImageUrls = const [],
    this.priceMinor = 0,
    this.mrpMinor,
    this.isAvailable = true,
    this.stockQuantity,
    this.categoryName,
    this.catalogSectionId,
    this.masterProductId,
    this.requiresPreparation = true,
  });

  final String id;
  final String name;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final List<String> galleryImageUrls;
  final int priceMinor;
  final int? mrpMinor;
  final bool isAvailable;
  final int? stockQuantity;
  final String? categoryName;
  final String? catalogSectionId;
  final String? masterProductId;
  final bool requiresPreparation;

  factory VendorProduct.fromJson(Map<String, dynamic> json) {
    return VendorProduct(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      imageUrl: ApiUrlResolver.resolve(json['imageUrl'] as String?),
      galleryImageUrls: (json['galleryImageUrls'] as List<dynamic>? ?? [])
          .map((item) => ApiUrlResolver.resolve(item as String?) ?? '')
          .where((url) => url.isNotEmpty)
          .toList(),
      priceMinor: (json['priceMinor'] as num?)?.toInt() ?? 0,
      mrpMinor: (json['mrpMinor'] as num?)?.toInt(),
      isAvailable: json['isAvailable'] as bool? ?? true,
      stockQuantity:
          (json['stockQuantity'] as num?)?.toInt() ??
          (json['stockLeft'] as num?)?.toInt(),
      categoryName:
          json['catalogSectionName'] as String? ??
          json['categoryName'] as String?,
      catalogSectionId: json['catalogSectionId'] as String?,
      masterProductId: json['masterProductId'] as String?,
      requiresPreparation: json['requiresPreparation'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toCreateBody({
    required String title,
    String? description,
    required int priceMinor,
    int? mrpMinor,
    bool? available,
    String? categoryId,
    String? sectionName,
    String? masterProductId,
    String? imageUrl,
    List<String>? galleryImageUrls,
    bool? requiresPreparation,
  }) {
    final resolvedMrp = mrpMinor ?? priceMinor;
    return {
      'name': title,
      if (description != null && description.isNotEmpty)
        'description': description,
      'priceMinor': priceMinor,
      'mrpMinor': resolvedMrp,
      'isAvailable': ?available,
      'categoryId': ?categoryId,
      if (sectionName != null && sectionName.isNotEmpty)
        'sectionName': sectionName,
      'masterProductId': ?masterProductId,
      'imageUrl': ?imageUrl,
      if (galleryImageUrls != null && galleryImageUrls.isNotEmpty)
        'galleryImageUrls': galleryImageUrls,
      'requiresPreparation': requiresPreparation ?? this.requiresPreparation,
    };
  }

  CatalogItem toCatalogItem() {
    return CatalogItem(
      id: id,
      name: name,
      description: description ?? subtitle ?? '',
      priceLabel: formatRupeeMinor(priceMinor),
      category: categoryName?.trim() ?? '',
      isAvailable: isAvailable,
      imageUrl: imageUrl,
      galleryImageUrls: galleryImageUrls.isNotEmpty
          ? galleryImageUrls
          : [?imageUrl].whereType<String>().toList(),
      masterProductId: masterProductId,
      catalogSectionId: catalogSectionId,
      requiresPreparation: requiresPreparation,
    );
  }

  static String formatRupeeMinor(int minor) {
    final rupees = minor / 100;
    if (rupees == rupees.roundToDouble()) {
      return '₹${rupees.round()}';
    }
    return '₹${rupees.toStringAsFixed(2)}';
  }
}

class MasterProductHit {
  const MasterProductHit({
    required this.id,
    required this.name,
    this.brand,
    this.imageUrl,
    this.suggestedMrpMinor,
    this.section,
    this.quantityLabel,
    this.isVeg,
    this.kind,
  });

  final String id;
  final String name;
  final String? brand;
  final String? imageUrl;
  final int? suggestedMrpMinor;
  final String? section;
  final String? quantityLabel;
  final bool? isVeg;
  final String? kind;

  factory MasterProductHit.fromJson(Map<String, dynamic> json) {
    return MasterProductHit(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String?,
      imageUrl: json['imageUrl'] as String?,
      suggestedMrpMinor: (json['suggestedMrpMinor'] as num?)?.toInt(),
      section: json['section'] as String?,
      quantityLabel: json['quantityLabel'] as String?,
      isVeg: json['isVeg'] as bool?,
      kind: json['kind'] as String?,
    );
  }

  String get displayName =>
      brand == null || brand!.isEmpty ? name : '$brand $name';
}

class CatalogSection {
  const CatalogSection({
    required this.id,
    required this.name,
    this.imageUrl,
    this.sortOrder = 0,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final int sortOrder;

  factory CatalogSection.fromJson(Map<String, dynamic> json) {
    return CatalogSection(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      imageUrl: ApiUrlResolver.resolve(json['imageUrl'] as String?),
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }

  CatalogSection copyWith({
    String? id,
    String? name,
    String? imageUrl,
    int? sortOrder,
    bool clearImageUrl = false,
  }) {
    return CatalogSection(
      id: id ?? this.id,
      name: name ?? this.name,
      imageUrl: clearImageUrl ? null : imageUrl ?? this.imageUrl,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}
