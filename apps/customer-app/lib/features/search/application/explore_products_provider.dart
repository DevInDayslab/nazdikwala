import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../discovery/application/discovery_provider.dart';
import '../../discovery/data/discovery_models.dart';

/// How many nearby shops the Explore feed borrows products from.
const kExploreProductShops = 6;

const _perShop = 6;

/// Products for the idle Explore feed. Discovery only returns products for a
/// typed query, so they come from each nearby shop's own list, dealt one per
/// shop in turn so a single shop does not fill the row.
List<SearchProductHit> watchExploreProducts(
  WidgetRef ref,
  List<DiscoveryVendor> vendors,
) {
  final shops = [
    for (final vendor in vendors)
      if (vendor.vendorKind != 'SERVICE_PROVIDER') vendor,
  ].take(kExploreProductShops).toList();
  final lists = [
    for (final shop in shops)
      ref.watch(vendorProductsProvider(shop.id)).asData?.value ??
          const <DiscoveryProduct>[],
  ];

  return [
    for (var i = 0; i < _perShop; i++)
      for (var s = 0; s < shops.length; s++)
        if (i < lists[s].length && lists[s][i].isAvailable)
          SearchProductHit(product: lists[s][i], vendor: shops[s]),
  ];
}
