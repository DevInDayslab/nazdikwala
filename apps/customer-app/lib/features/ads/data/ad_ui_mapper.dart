import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../search/data/search_models.dart';
import '../domain/ad_placement.dart';

abstract final class AdUiMapper {
  static SearchResultItem toSearchResult(AdPlacement placement) {
    final price = placement.productPriceMinor != null
        ? '₹${(placement.productPriceMinor! / 100).toStringAsFixed(0)}'
        : 'View shop';
    final distance = placement.distanceMeters != null
        ? '${(placement.distanceMeters! / 1000).toStringAsFixed(1)} km'
        : 'Nearby';

    return SearchResultItem(
      name: placement.isProduct
          ? (placement.productName ?? placement.title)
          : (placement.vendorName ?? placement.title),
      specification: placement.isProduct
          ? (placement.vendorName ?? placement.vendorLocality ?? '')
          : (placement.vendorLocality ?? 'Sponsored vendor'),
      price: price,
      sellerName: placement.vendorName ?? placement.title,
      sellerRating: 4.5,
      distance: distance,
      imageColor: const Color(0xFFE8ECF4),
      placeholderIcon: placement.isProduct
          ? LucideIcons.shoppingBag
          : LucideIcons.store,
      isSponsored: true,
      imageUrl: placement.imageUrl,
      productId: placement.productId,
      shopId: placement.vendorId,
      adId: placement.id,
    );
  }
}
