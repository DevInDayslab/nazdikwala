import 'package:flutter/foundation.dart' show kDebugMode;

import '../../../core/network/api_url_resolver.dart';
import '../../discovery/data/discovery_models.dart';
import 'explore_post.dart';

/// Posts built on the phone from nearby products, one per shop, for when the
/// server has no real posts yet. They have no like count or public link.
List<ExplorePost> localPostsFromProducts(List<SearchProductHit> hits) {
  final byShop = <String, List<SearchProductHit>>{};
  for (final hit in hits) {
    byShop.putIfAbsent(hit.vendor.id, () => []).add(hit);
  }
  return [
    for (final entry in byShop.entries)
      ExplorePost(
        id: 'shop-${entry.key}',
        isLocal: true,
        shop: PostShop(
          id: entry.key,
          name: entry.value.first.vendor.name,
          imageUrl:
              ApiUrlResolver.resolve(entry.value.first.vendor.imageUrl) ??
              debugPhoto('shop-${entry.key}', size: 200),
          category: entry.value.first.vendor.category,
        ),
        distanceLabel: entry.value.first.vendor.distance,
        caption: entry.value.map((hit) => hit.product.name).take(3).join(', '),
        images: [
          for (final hit in entry.value)
            ?(ApiUrlResolver.resolve(hit.product.imageUrl) ??
                debugPhoto(hit.product.id)),
        ],
        createdAt: entry.value
            .map((hit) => hit.product.createdAt)
            .whereType<DateTime>()
            .fold<DateTime?>(
              kDebugMode
                  ? DateTime.now().subtract(
                      Duration(hours: 2 + entry.key.hashCode.abs() % 200),
                    )
                  : null,
              (a, b) => a == null || b.isAfter(a) ? b : a,
            ),
      ),
  ];
}
