import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/data/discovery_models.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';
import 'home_feed_sections.dart';
import 'home_sponsored_banner.dart';
import 'home_trust_banner.dart';

class HomeFeedSection extends StatelessWidget {
  const HomeFeedSection({
    super.key,
    required this.city,
    this.sponsoredBanners = HomeMockData.sponsoredBanners,
    this.sellers = HomeMockData.topSellers,
    this.products = HomeMockData.topProducts,
    this.sponsoredBannersLoading = false,
    this.sellersLoading = false,
    this.productsLoading = false,
    this.onSellersSeeAll,
    this.productVendor,
  });

  final String city;
  final List<HomeSponsoredBannerData> sponsoredBanners;
  final List<HomeSellerItem> sellers;
  final List<HomeProductItem> products;
  final bool sponsoredBannersLoading;
  final bool sellersLoading;
  final bool productsLoading;
  final VoidCallback? onSellersSeeAll;
  final DiscoveryVendor? productVendor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSponsoredBanner(
          banners: sponsoredBanners,
          isLoading: sponsoredBannersLoading,
        ),
        const VGapPx(20),
        HomeSellersSection(
          sellers: sellers,
          isLoading: sellersLoading,
          onSeeAll: onSellersSeeAll,
        ),
        const VGapPx(20),
        HomeProductsSection(
          products: products,
          isLoading: productsLoading,
          productVendor: productVendor,
        ),
        const VGapPx(20),
        HomeTrustBanner(headline: HomeMockData.trustHeadline(city)),
        const VGapPx(16),
      ],
    );
  }
}
