import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/data/discovery_models.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';
import 'home_brands_section.dart';
import 'home_feed_sections.dart';
import 'home_nearby_feed.dart';

class HomeFeedSection extends StatelessWidget {
  const HomeFeedSection({
    super.key,
    required this.city,
    this.sellers = HomeMockData.topSellers,
    this.products = HomeMockData.topProducts,
    this.sellersLoading = false,
    this.productsLoading = false,
    this.onSellersSeeAll,
    this.productVendors = const {},
    this.onBrandTap,
  });

  final String city;
  final List<HomeSellerItem> sellers;
  final List<HomeProductItem> products;
  final bool sellersLoading;
  final bool productsLoading;
  final VoidCallback? onSellersSeeAll;

  /// The shop each product comes from, by shop id.
  final Map<String, DiscoveryVendor> productVendors;
  final ValueChanged<String>? onBrandTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeProductsSection(
          products: products,
          isLoading: productsLoading,
          productVendors: productVendors,
          onSeeAll: onSellersSeeAll,
        ),
        if (onBrandTap != null) ...[
          const VGapPx(20),
          HomeBrandsSection(
            brands: HomeMockData.sampleBrands,
            onBrandTap: onBrandTap!,
          ),
        ],
        const HomeNearbyFeed(),
        // extendBody reports the floating bar's height as bottom padding.
        SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
      ],
    );
  }
}
