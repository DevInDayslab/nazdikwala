import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/platform_features.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/application/discovery_radius.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import '../../../profile/application/profile_provider.dart';
import '../../../search/application/explore_products_provider.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';
import 'home_feed_section.dart';
import 'home_promo_cards.dart';

class HomeDiscoveryFeed extends ConsumerWidget {
  const HomeDiscoveryFeed({super.key, this.onBrandTap});

  final ValueChanged<String>? onBrandTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final city = ref.watch(onboardingProvider).city;
    final isPremium = ref.watch(isPremiumProvider);
    final homeParams = homeDiscoveryParams.copyWith(
      radiusMeters: clientDiscoveryRadius(
        isPremium: isPremium,
        premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
      ),
    );
    final discovery = ref.watch(discoveryResultProvider(homeParams));

    final sellers = discovery.maybeWhen(
      data: (result) {
        if (result.vendors.isEmpty) {
          return AppConfig.useApi
              ? const <HomeSellerItem>[]
              : HomeMockData.topSellers;
        }
        return result.vendors.take(6).map(VendorUiMapper.toHomeSeller).toList();
      },
      orElse: () =>
          AppConfig.useApi ? const <HomeSellerItem>[] : HomeMockData.topSellers,
    );

    // Borrowed from several shops: the nearest one may list nothing.
    final vendors = discovery.asData?.value.vendors ?? const [];
    final hits = watchExploreProducts(ref, vendors);
    final productsLoading =
        (discovery.isLoading && !discovery.hasValue) ||
        (hits.isEmpty &&
            vendors
                .take(kExploreProductShops)
                .any((v) => ref.watch(vendorProductsProvider(v.id)).isLoading));
    final products = AppConfig.useApi
        ? [
            for (final hit in hits.take(8))
              VendorUiMapper.toHomeProduct(hit.product),
          ]
        : HomeMockData.topProducts;

    return Column(
      children: [
        VGapPx(12),
        HomePromoCards(
          onNearYouTap: () => context.push(AppRoutes.shopsNearYou),
          onGoBeyondTap: canBuyPremium
              ? () => context.push(AppRoutes.profilePremium)
              : null,
          nearYouCountLoading: discovery.isLoading && !discovery.hasValue,
          nearYouStoreCount: discovery.maybeWhen(
            skipLoadingOnReload: true,
            data: (result) => result.vendors.length,
            orElse: () => null,
          ),
        ),
        VGapPx(18),
        HomeFeedSection(
          city: city,
          sellers: sellers,
          sellersLoading: discovery.isLoading && !discovery.hasValue,
          productsLoading: productsLoading,
          products: products,
          productVendors: {for (final hit in hits) hit.vendor.id: hit.vendor},
          onSellersSeeAll: () => context.push(AppRoutes.shopsNearYou),
          onBrandTap: onBrandTap,
        ),
      ],
    );
  }
}
