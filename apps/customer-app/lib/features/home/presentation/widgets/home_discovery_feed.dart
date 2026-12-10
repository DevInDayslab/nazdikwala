import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/location/location_provider.dart';
import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../ads/application/ad_provider.dart';
import '../../../ads/domain/ad_placement.dart';
import '../../../discovery/application/discovery_provider.dart';
import '../../../discovery/application/discovery_radius.dart';
import '../../../discovery/data/vendor_ui_mapper.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import '../../../profile/application/profile_provider.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';
import 'home_feed_section.dart';
import 'home_promo_cards.dart';

class HomeDiscoveryFeed extends ConsumerWidget {
  const HomeDiscoveryFeed({super.key, this.onAdTap, this.onBrandTap});

  final void Function(AdPlacement placement)? onAdTap;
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

    final locationReady =
        ref.watch(onboardingProvider).hasUserChosenLocation ||
        ref.watch(geoLocationProvider).hasValue;
    final coordinates = ref.watch(currentCoordinatesProvider);
    final homeAds = locationReady
        ? ref.watch(
            homeAdPlacementsProvider((
              lat: coordinates.latitude,
              lng: coordinates.longitude,
              categoryId: null,
            )),
          )
        : const AsyncValue<List<AdPlacement>>.loading();

    final sponsoredBanners = homeAds.maybeWhen(
      data: (placements) {
        if (placements.isEmpty) {
          return AppConfig.useApi
              ? const <HomeSponsoredBannerData>[]
              : HomeMockData.sponsoredBanners;
        }
        return placements
            .take(3)
            .map(
              (placement) => HomeSponsoredBannerData(
                adId: placement.id,
                vendorId: placement.vendorId,
                productId: placement.productId,
                imageUrl: placement.imageUrl,
                badgeLabel: placement.label,
                headline: placement.title,
                subtitle: placement.vendorLocality ?? placement.vendorName,
                ctaLabel: 'Shop now',
                onTap: () => onAdTap?.call(placement),
              ),
            )
            .toList();
      },
      orElse: () => AppConfig.useApi
          ? const <HomeSponsoredBannerData>[]
          : HomeMockData.sponsoredBanners,
    );

    final productsLoading = discovery.when(
      skipLoadingOnReload: true,
      data: (result) {
        if (result.vendors.isEmpty) {
          return false;
        }
        return ref
            .watch(vendorProductsProvider(result.vendors.first.id))
            .isLoading;
      },
      error: (_, _) => false,
      loading: () => true,
    );

    final products = discovery.maybeWhen(
      data: (result) {
        if (result.vendors.isEmpty) {
          return AppConfig.useApi
              ? const <HomeProductItem>[]
              : HomeMockData.topProducts;
        }
        final vendor = result.vendors.first;
        return ref
            .watch(vendorProductsProvider(vendor.id))
            .maybeWhen(
              data: (productList) {
                if (productList.isEmpty) {
                  return AppConfig.useApi
                      ? const <HomeProductItem>[]
                      : HomeMockData.topProducts;
                }
                return productList
                    .take(4)
                    .map(VendorUiMapper.toHomeProduct)
                    .toList();
              },
              orElse: () => AppConfig.useApi
                  ? const <HomeProductItem>[]
                  : HomeMockData.topProducts,
            );
      },
      orElse: () => AppConfig.useApi
          ? const <HomeProductItem>[]
          : HomeMockData.topProducts,
    );

    return Column(
      children: [
        VGapPx(18),
        HomePromoCards(
          onNearYouTap: () => context.push(AppRoutes.shopsNearYou),
          onGoBeyondTap: () => context.push(AppRoutes.profilePremium),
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
          sponsoredBanners: sponsoredBanners,
          sponsoredBannersLoading: homeAds.isLoading,
          sellers: sellers,
          sellersLoading: discovery.isLoading && !discovery.hasValue,
          productsLoading: productsLoading,
          products: products,
          productVendor: discovery.maybeWhen(
            data: (result) =>
                result.vendors.isEmpty ? null : result.vendors.first,
            orElse: () => null,
          ),
          onSellersSeeAll: () => context.push(AppRoutes.shopsNearYou),
          onBrandTap: onBrandTap,
        ),
      ],
    );
  }
}
