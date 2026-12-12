import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/location/location_provider.dart';
import '../../../ads/application/ad_provider.dart';
import '../../../ads/domain/ad_placement.dart';
import '../../../onboarding/application/onboarding_provider.dart';
import '../../data/home_feed_models.dart';
import '../../data/home_mock_data.dart';

/// The home carousel's paid placements for the current location.
({List<HomeSponsoredBannerData> banners, bool isLoading}) watchHomeBanners(
  WidgetRef ref, {
  void Function(AdPlacement placement)? onAdTap,
}) {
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
      // A slide without a picture is just a large blank block.
      return placements
          .where((placement) => placement.imageUrl?.trim().isNotEmpty ?? false)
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

  return (
    banners: sponsoredBanners,
    isLoading: homeAds.isLoading && !homeAds.hasValue,
  );
}
