/// Vendor catalog list item for the Catalog Manager screen.
///
/// Local preview state until catalogue APIs are wired. [priceLabel] is
/// display-only; authoritative pricing lives on the backend.
class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.name,
    required this.priceLabel,
    required this.category,
    required this.isAvailable,
    this.description = '',
    this.imageUrl,
    this.masterProductId,
    this.masterProductName,
  });

  final String id;
  final String name;
  final String description;
  final String priceLabel;
  final CatalogItemCategory category;
  final bool isAvailable;

  /// Optional local asset path or remote URL for the list thumbnail.
  final String? imageUrl;
  final String? masterProductId;
  final String? masterProductName;

  /// Numeric rupees parsed from [priceLabel] for edit forms (display helper).
  int get priceRupees {
    final digits = priceLabel.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 0;
  }

  CatalogItem copyWith({
    String? id,
    String? name,
    String? description,
    String? priceLabel,
    CatalogItemCategory? category,
    bool? isAvailable,
    String? imageUrl,
    String? masterProductId,
    String? masterProductName,
    bool clearMasterProduct = false,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceLabel: priceLabel ?? this.priceLabel,
      category: category ?? this.category,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: imageUrl ?? this.imageUrl,
      masterProductId:
          clearMasterProduct ? null : masterProductId ?? this.masterProductId,
      masterProductName: clearMasterProduct
          ? null
          : masterProductName ?? this.masterProductName,
    );
  }
}

enum CatalogItemCategory { snacks, dairy, services, other }

extension CatalogItemCategoryX on CatalogItemCategory {
  String get label => switch (this) {
    CatalogItemCategory.snacks => 'Snacks',
    CatalogItemCategory.dairy => 'Dairy',
    CatalogItemCategory.services => 'Services',
    CatalogItemCategory.other => 'Other',
  };
}

/// Preview catalogue matching the Catalog Manager design mock.
abstract final class CatalogPreviewData {
  static const items = <CatalogItem>[
    CatalogItem(
      id: 'parle-g',
      name: 'Parle-G Biscuits',
      description: 'Glucose biscuits pack',
      priceLabel: '₹10',
      category: CatalogItemCategory.snacks,
      isAvailable: true,
      imageUrl: 'assets/images/catalog/parle_g.jpg',
    ),
    CatalogItem(
      id: 'maggi',
      name: 'Maggi 2-Minute',
      description: 'Instant noodles 70g',
      priceLabel: '₹14',
      category: CatalogItemCategory.snacks,
      isAvailable: false,
      imageUrl: 'assets/images/catalog/maggi.jpg',
    ),
    CatalogItem(
      id: 'amul-milk',
      name: 'Amul Milk 500ml',
      description: 'Toned milk, 500ml pouch',
      priceLabel: '₹30',
      category: CatalogItemCategory.dairy,
      isAvailable: true,
      imageUrl: 'assets/images/catalog/amul_milk.jpg',
    ),
    CatalogItem(
      id: 'ac-gas',
      name: 'AC Gas Refill',
      description: 'Home AC gas refill service',
      priceLabel: '₹800',
      category: CatalogItemCategory.services,
      isAvailable: true,
      imageUrl: 'assets/images/catalog/ac_gas.jpg',
    ),
  ];
}
