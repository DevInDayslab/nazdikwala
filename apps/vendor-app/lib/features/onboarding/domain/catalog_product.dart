/// Master-catalogue item shown during vendor onboarding catalog setup.
///
/// Live lists come from `GET /v1/master-products`.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.mrpRupees,
    required this.filterId,
    this.masterProductId,
    this.imageUrl,
    this.quantityLabel,
    this.isVeg,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final int mrpRupees;
  final String filterId;
  final String? masterProductId;
  final String? imageUrl;
  final String? quantityLabel;
  final bool? isVeg;
  final bool isCustom;
}

class CategoryCatalog {
  const CategoryCatalog({
    required this.filters,
    required this.products,
    required this.searchHint,
    required this.isService,
  });

  final List<String> filters;
  final List<CatalogProduct> products;
  final String searchHint;
  final bool isService;

  bool get showBillingBaba => !isService;

  factory CategoryCatalog.empty({
    required bool isService,
    String searchHint = 'Search your items',
  }) {
    return CategoryCatalog(
      filters: const ['All'],
      products: const [],
      searchHint: searchHint,
      isService: isService,
    );
  }
}
