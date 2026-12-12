const kMaxCatalogProductPhotos = 5;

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
    this.galleryImageUrls = const [],
    this.masterProductId,
    this.masterProductName,
    this.mrpRupees,
    this.catalogSectionId,
    this.requiresPreparation = true,
  });

  final String id;
  final String name;
  final String description;
  final String priceLabel;

  /// Vendor-defined section label (e.g. Snacks, Services).
  final String category;
  final bool isAvailable;

  /// Optional local asset path or remote URL for the list thumbnail.
  final String? imageUrl;

  /// Up to five product photos (first is also exposed as [imageUrl] for lists).
  final List<String> galleryImageUrls;
  final String? masterProductId;
  final String? masterProductName;
  final int? mrpRupees;
  final String? catalogSectionId;
  final bool requiresPreparation;

  /// Selling price in rupees parsed from [priceLabel].
  int get priceRupees {
    final digits = priceLabel.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits) ?? 0;
  }

  int get displayMrpRupees => mrpRupees ?? priceRupees;

  CatalogItem copyWith({
    String? id,
    String? name,
    String? description,
    String? priceLabel,
    String? category,
    bool? isAvailable,
    String? imageUrl,
    List<String>? galleryImageUrls,
    String? masterProductId,
    String? masterProductName,
    int? mrpRupees,
    String? catalogSectionId,
    bool? requiresPreparation,
    bool clearMasterProduct = false,
    bool clearCatalogSection = false,
  }) {
    return CatalogItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      priceLabel: priceLabel ?? this.priceLabel,
      category: category ?? this.category,
      isAvailable: isAvailable ?? this.isAvailable,
      imageUrl: imageUrl ?? this.imageUrl,
      galleryImageUrls: galleryImageUrls ?? this.galleryImageUrls,
      masterProductId: clearMasterProduct
          ? null
          : masterProductId ?? this.masterProductId,
      masterProductName: clearMasterProduct
          ? null
          : masterProductName ?? this.masterProductName,
      mrpRupees: mrpRupees ?? this.mrpRupees,
      catalogSectionId: clearCatalogSection
          ? null
          : catalogSectionId ?? this.catalogSectionId,
      requiresPreparation: requiresPreparation ?? this.requiresPreparation,
    );
  }
}

List<String> photoUrlsForCatalogItem(CatalogItem? item) {
  if (item == null) return const [];
  final seen = <String>{};
  final out = <String>[];
  void add(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty || !seen.add(trimmed)) return;
    out.add(trimmed);
  }

  add(item.imageUrl);
  for (final url in item.galleryImageUrls) {
    add(url);
  }
  return out.length > kMaxCatalogProductPhotos
      ? out.sublist(0, kMaxCatalogProductPhotos)
      : out;
}

List<String> mergeCatalogCategories(
  Iterable<String> preferred, [
  Iterable<String> fromItems = const [],
]) {
  final seen = <String>{};
  final out = <String>[];
  for (final raw in [...preferred, ...fromItems]) {
    final name = raw.trim();
    if (name.isEmpty) continue;
    if (seen.add(name.toLowerCase())) out.add(name);
  }
  return out;
}

/// Preview catalogue matching the Catalog Manager design mock.
abstract final class CatalogPreviewData {
  static const items = <CatalogItem>[
    CatalogItem(
      id: 'parle-g',
      name: 'Parle-G Biscuits',
      description: 'Glucose biscuits pack',
      priceLabel: '₹10',
      category: 'Snacks',
      isAvailable: true,
      imageUrl: 'assets/images/catalog/parle_g.jpg',
      catalogSectionId: 'preview-snacks',
    ),
    CatalogItem(
      id: 'maggi',
      name: 'Maggi 2-Minute',
      description: 'Instant noodles 70g',
      priceLabel: '₹14',
      category: 'Snacks',
      isAvailable: false,
      imageUrl: 'assets/images/catalog/maggi.jpg',
      catalogSectionId: 'preview-snacks',
    ),
    CatalogItem(
      id: 'amul-milk',
      name: 'Amul Milk 500ml',
      description: 'Toned milk, 500ml pouch',
      priceLabel: '₹30',
      category: 'Dairy',
      isAvailable: true,
      imageUrl: 'assets/images/catalog/amul_milk.jpg',
      catalogSectionId: 'preview-dairy',
    ),
    CatalogItem(
      id: 'ac-gas',
      name: 'AC Gas Refill',
      description: 'Home AC gas refill service',
      priceLabel: '₹800',
      category: 'Services',
      isAvailable: true,
      imageUrl: 'assets/images/catalog/ac_gas.jpg',
      catalogSectionId: 'preview-services',
    ),
  ];

  static List<String> get categories =>
      mergeCatalogCategories(const [], items.map((item) => item.category));
}
