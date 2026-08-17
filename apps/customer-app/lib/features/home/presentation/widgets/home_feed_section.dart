import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';
import 'home_feed_sections.dart';
import 'home_sponsored_banner.dart';
import 'home_trust_banner.dart';

class HomeFeedSection extends StatelessWidget {
  const HomeFeedSection({
    super.key,
    required this.city,
    this.sponsoredBanner = HomeMockData.sponsoredBanner,
    this.sellers = HomeMockData.topSellers,
    this.products = HomeMockData.topProducts,
    this.brands = HomeMockData.topBrands,
    this.onSellersSeeAll,
    this.onProductsSeeAll,
    this.onBrandsSeeAll,
    this.onBrandTap,
  });

  final String city;
  final HomeSponsoredBannerData sponsoredBanner;
  final List<HomeSellerItem> sellers;
  final List<HomeProductItem> products;
  final List<HomeBrandItem> brands;
  final VoidCallback? onSellersSeeAll;
  final VoidCallback? onProductsSeeAll;
  final VoidCallback? onBrandsSeeAll;
  final ValueChanged<HomeBrandItem>? onBrandTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSponsoredBanner(data: sponsoredBanner),
        const VGapPx(20),
        HomeSellersSection(
          sellers: sellers,
          onSeeAll: onSellersSeeAll,
        ),
        const VGapPx(20),
        HomeProductsSection(
          products: products,
          onSeeAll: onProductsSeeAll,
        ),
        const VGapPx(20),
        HomeBrandsSection(
          brands: brands,
          onSeeAll: onBrandsSeeAll,
          onBrandTap: onBrandTap,
        ),
        const VGapPx(20),
        HomeTrustBanner(headline: HomeMockData.trustHeadline(city)),
        const VGapPx(16),
      ],
    );
  }
}
