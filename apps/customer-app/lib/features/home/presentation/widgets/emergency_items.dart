import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/data/discovery_models.dart';

/// Chemist shelves are small, so take more than the usual preview.
final _chemistProductsProvider =
    FutureProvider.family<List<DiscoveryProduct>, String>(
      (ref, vendorId) => ref
          .watch(discoveryRepositoryProvider)
          .getVendorProducts(vendorId, limit: 50),
    );

// ponytail: chemist products carry no category, so they are sorted by name.
// Replace with a backend tag when vendors can set one.
final _sections = <(String, RegExp?)>[
  (
    'Fever, pain & cold',
    RegExp(
      r'calpol|dolo|crocin|paracetamol|combiflam|disprin|vicks|volini|zandu'
      r'|balm|cough|electral|\bors\b',
      caseSensitive: false,
    ),
  ),
  (
    'First aid & hygiene',
    RegExp(
      r'band-?aid|bandage|cotton|gauze|saniti[sz]er|dettol|savlon|antiseptic'
      r'|thermometer|mask',
      caseSensitive: false,
    ),
  ),
  (
    'Baby care',
    RegExp(
      r'baby|huggies|pampers|cerelac|lactogen|diaper',
      caseSensitive: false,
    ),
  ),
  ('Personal care & more', null),
];

/// Everything the given chemists sell, pooled and split into sections.
List<(String, List<SearchProductHit>)> watchEmergencyItems(
  WidgetRef ref,
  List<DiscoveryVendor> chemists,
) {
  final grouped = {
    for (final (title, _) in _sections) title: <SearchProductHit>[],
  };
  // Nearest chemists first, as discovery returns them.
  for (final shop in chemists.take(10)) {
    final products =
        ref.watch(_chemistProductsProvider(shop.id)).asData?.value ??
        const <DiscoveryProduct>[];
    for (final product in products) {
      if (!product.isAvailable) continue;
      final (title, _) = _sections.firstWhere(
        (section) => section.$2?.hasMatch(product.name) ?? true,
      );
      grouped[title]!.add(SearchProductHit(product: product, vendor: shop));
    }
  }
  return [
    for (final MapEntry(:key, :value) in grouped.entries)
      if (value.isNotEmpty) (key, value),
  ];
}
