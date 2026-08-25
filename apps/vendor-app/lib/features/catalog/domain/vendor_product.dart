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
