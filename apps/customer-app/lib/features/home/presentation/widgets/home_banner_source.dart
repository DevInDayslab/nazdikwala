import 'package:flutter/painting.dart';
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
              designColor: _color(placement.bannerColor),
              badgeLabel: _clean(placement.label, 18, 'Sponsored'),
              headline: _clean(
                placement.title,
                60,
                (placement.vendorName ?? '').isEmpty
                    ? 'Visit our shop'
                    : placement.vendorName!,
              ),
              subtitle: _clean(
                placement.vendorLocality ?? placement.vendorName,
                40,
                '',
              ).nullIfEmpty,
              ctaLabel: placement.productId == null ? 'Visit shop' : 'Shop now',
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

Color? _color(String? hex) {
  final value = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}

/// Vendors type these lines, so keep them tidy on a slide that is part of the
/// app's own chrome: one spaced line, a sensible length, never empty.
String _clean(String? text, int max, String fallback) {
  final line = (text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();
  if (line.isEmpty) return fallback;
  return line.length <= max
      ? line
      : '${line.substring(0, max - 1).trimRight()}…';
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
