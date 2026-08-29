import '../domain/catalog_item.dart';

class VendorProduct {
  const VendorProduct({
    required this.id,
    required this.name,
    this.subtitle,
    this.description,
    this.imageUrl,
    this.priceMinor = 0,
    this.mrpMinor,
    this.isAvailable = true,
    this.stockQuantity,
    this.categoryName,
    this.catalogSectionId,
    this.masterProductId,
  });

  final String id;
  final String name;
  final String? subtitle;
  final String? description;
  final String? imageUrl;
  final int priceMinor;
  final int? mrpMinor;
  final bool isAvailable;
  final int? stockQuantity;
  final String? categoryName;
  final String? catalogSectionId;
  final String? masterProductId;

  factory VendorProduct.fromJson(Map<String, dynamic> json) {
    return VendorProduct(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      priceMinor: (json['priceMinor'] as num?)?.toInt() ?? 0,
      mrpMinor: (json['mrpMinor'] as num?)?.toInt(),
      isAvailable: json['isAvailable'] as bool? ?? true,
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ??
          (json['stockLeft'] as num?)?.toInt(),
      categoryName: json['catalogSectionName'] as String? ??
          json['categoryName'] as String?,
      catalogSectionId: json['catalogSectionId'] as String?,
      masterProductId: json['masterProductId'] as String?,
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
  }) {
    final resolvedMrp = mrpMinor ?? priceMinor;
    return {
      'name': title,
      if (description != null && description.isNotEmpty)
        'description': description,
      'priceMinor': priceMinor,
      'mrpMinor': resolvedMrp,
      if (available != null) 'isAvailable': available,
      if (categoryId != null) 'categoryId': categoryId,
      if (sectionName != null && sectionName.isNotEmpty)
        'sectionName': sectionName,
      if (masterProductId != null) 'masterProductId': masterProductId,
    };
  }

  CatalogItem toCatalogItem() {
    return CatalogItem(
      id: id,
      name: name,
      description: description ?? subtitle ?? '',
      priceLabel: formatRupeeMinor(priceMinor),
      category: _categoryFromName(categoryName),
      isAvailable: isAvailable,
      imageUrl: imageUrl,
      masterProductId: masterProductId,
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
  });

  final String id;
  final String name;
  final String? brand;
  final String? imageUrl;
  final int? suggestedMrpMinor;

  factory MasterProductHit.fromJson(Map<String, dynamic> json) {
    return MasterProductHit(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String?,
      imageUrl: json['imageUrl'] as String?,
      suggestedMrpMinor: (json['suggestedMrpMinor'] as num?)?.toInt(),
    );
  }

  String get displayName =>
      brand == null || brand!.isEmpty ? name : '$brand $name';
}

CatalogItemCategory _categoryFromName(String? name) {
  final normalized = name?.trim().toLowerCase() ?? '';
  if (normalized.contains('service')) {
    return CatalogItemCategory.services;
  }
  if (normalized.contains('dairy') || normalized.contains('milk')) {
    return CatalogItemCategory.dairy;
  }
  if (normalized.contains('snack')) {
    return CatalogItemCategory.snacks;
  }
  return CatalogItemCategory.other;
}
