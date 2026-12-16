import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../search/data/search_mock_data.dart';
import '../../search/data/search_models.dart';
import '../data/discovery_models.dart';
import '../data/discovery_repository_impl.dart';
import '../repository/discovery_repository.dart';
import '../../profile/application/profile_provider.dart';
import 'discovery_radius.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  return DiscoveryRepositoryImpl(ref.watch(apiClientProvider));
});

final discoveryCategoriesProvider =
    FutureProvider.family<List<DiscoveryCategory>, String?>((
      ref,
      vendorKind,
    ) async {
      if (!AppConfig.useApi) {
        return const [];
      }
      return ref
          .watch(discoveryRepositoryProvider)
          .listCategories(vendorKind: vendorKind);
    });

final discoveryQueryProvider =
    Provider.family<DiscoveryQuery, DiscoveryQueryParams>((ref, params) {
      final coordinates = ref.watch(currentCoordinatesProvider);
      // The one place the plan limits are applied to discovery lists.
      final isPremium = ref.watch(isPremiumProvider);
      return DiscoveryQuery(
        lat: coordinates.latitude,
        lng: coordinates.longitude,
        // A list that did not pick a radius gets the Premium one.
        radiusMeters: !isPremium
            ? math.min(params.radiusMeters, kFreeDiscoveryRadiusMeters)
            : params.radiusMeters == kListRadiusMeters
            ? ref.watch(premiumRadiusMetersProvider)
            : params.radiusMeters,
        query: params.query,
        category: params.category,
        vendorKind: params.vendorKind,
        openNow: params.openNow,
        lateNight: params.lateNight,
        minRating: params.minRating,
        sortBy: params.sortBy,
        surface: params.surface,
        limit: isPremium
            ? params.limit
            : math.min(params.limit, kFreeShopLimit),
        cursor: params.cursor,
      );
    });

final discoveryResultProvider =
    FutureProvider.family<DiscoveryResult, DiscoveryQueryParams>((
      ref,
      params,
    ) async {
      if (!AppConfig.useApi) {
        return const DiscoveryResult();
      }
      await awaitResolvedCoordinates(ref);
      final query = ref.watch(discoveryQueryProvider(params));
      return ref.watch(discoveryRepositoryProvider).discover(query);
    });

/// Shops for the Home "Near You" card: the same 5 km total for every account,
/// so it skips the plan limits in [discoveryQueryProvider].
final nearYouCountProvider = FutureProvider<int>((ref) async {
  if (!AppConfig.useApi) return 0;
  await awaitResolvedCoordinates(ref);
  final coordinates = ref.watch(currentCoordinatesProvider);
  final result = await ref
      .watch(discoveryRepositoryProvider)
      .discover(
        DiscoveryQuery(
          lat: coordinates.latitude,
          lng: coordinates.longitude,
          radiusMeters: kListRadiusMeters,
          limit: kDiscoveryPageLimit,
        ),
      );
  return result.vendors.length;
});

final vendorDetailProvider = FutureProvider.family<DiscoveryVendor, String>((
  ref,
  vendorId,
) async {
  await awaitResolvedCoordinates(ref);
  final coordinates = ref.watch(currentCoordinatesProvider);
  return ref
      .watch(discoveryRepositoryProvider)
      .getVendor(
        vendorId,
        lat: coordinates.latitude,
        lng: coordinates.longitude,
      );
});

const kVendorProductsPreviewLimit = 10;

final vendorProductsProvider =
    FutureProvider.family<List<DiscoveryProduct>, String>((ref, vendorId) {
      return ref
          .watch(discoveryRepositoryProvider)
          .getVendorProducts(vendorId, limit: kVendorProductsPreviewLimit);
    });

const kDiscoveryPageLimit = 100;
const kSearchTabRadiusMeters = kFreeDiscoveryRadiusMeters;
const kSearchSurface = 'search';

final searchTabResultsProvider = FutureProvider.family<SearchResult, String>((
  ref,
  query,
) async {
  final trimmed = query.trim();
  if (!AppConfig.useApi || trimmed.isEmpty) {
    return const SearchResult();
  }
  final coordinates = ref.watch(currentCoordinatesProvider);
  return ref
      .watch(discoveryRepositoryProvider)
      .search(
        trimmed,
        lat: coordinates.latitude,
        lng: coordinates.longitude,
        radiusMeters: ref.watch(discoveryRadiusProvider),
        limit: kDiscoveryPageLimit,
        surface: kSearchSurface,
      );
});

final searchResultsProvider = searchTabResultsProvider;

/// Radius of a list that has no radius picker of its own.
const kListRadiusMeters = 5000;

class DiscoveryQueryParams {
  const DiscoveryQueryParams({
    this.radiusMeters = kListRadiusMeters,
    this.query,
    this.category,
    this.vendorKind,
    this.openNow,
    this.lateNight,
    this.minRating,
    this.sortBy,
    this.surface,
    this.limit = kDiscoveryPageLimit,
    this.cursor,
  });

  final int radiusMeters;
  final String? query;
  final String? category;
  final String? vendorKind;
  final bool? openNow;
  final bool? lateNight;
  final double? minRating;
  final String? sortBy;
  final String? surface;
  final int limit;
  final String? cursor;

  DiscoveryQueryParams copyWith({
    int? radiusMeters,
    String? query,
    String? category,
    String? vendorKind,
    bool? openNow,
    bool? lateNight,
    double? minRating,
    String? sortBy,
    String? surface,
    int? limit,
    String? cursor,
  }) {
    return DiscoveryQueryParams(
      radiusMeters: radiusMeters ?? this.radiusMeters,
      query: query ?? this.query,
      category: category ?? this.category,
      vendorKind: vendorKind ?? this.vendorKind,
      openNow: openNow ?? this.openNow,
      lateNight: lateNight ?? this.lateNight,
      minRating: minRating ?? this.minRating,
      sortBy: sortBy ?? this.sortBy,
      surface: surface ?? this.surface,
      limit: limit ?? this.limit,
      cursor: cursor ?? this.cursor,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is DiscoveryQueryParams &&
        other.radiusMeters == radiusMeters &&
        other.query == query &&
        other.category == category &&
        other.vendorKind == vendorKind &&
        other.openNow == openNow &&
        other.lateNight == lateNight &&
        other.minRating == minRating &&
        other.sortBy == sortBy &&
        other.surface == surface &&
        other.limit == limit &&
        other.cursor == cursor;
  }

  @override
  int get hashCode => Object.hash(
    radiusMeters,
    query,
    category,
    vendorKind,
    openNow,
    lateNight,
    minRating,
    sortBy,
    surface,
    limit,
    cursor,
  );
}

const kHomeDiscoveryRadiusMeters = int.fromEnvironment(
  'HOME_DISCOVERY_RADIUS_METERS',
  defaultValue: kFreeDiscoveryRadiusMeters,
);

const homeDiscoveryParams = DiscoveryQueryParams(
  limit: kDiscoveryPageLimit,
  radiusMeters: kHomeDiscoveryRadiusMeters,
);

Future<void> refreshDiscovery(
  WidgetRef ref, {
  DiscoveryQueryParams params = homeDiscoveryParams,
}) async {
  // Pull to refresh asks for new data, not the cached copy.
  if (AppConfig.useApi) await ref.read(responseCacheProvider).clear();
  ref.invalidate(discoveryResultProvider);
  ref.invalidate(nearYouCountProvider);
  ref.invalidate(vendorProductsProvider);
  ref.invalidate(discoveryCategoriesProvider);
  ref.invalidate(searchResultsProvider);
  ref.invalidate(searchTabResultsProvider);
  ref.invalidate(searchTrendingProvider);
  return ref.read(discoveryResultProvider(params).future);
}

const exploreDiscoveryParams = DiscoveryQueryParams(
  limit: kDiscoveryPageLimit,
  radiusMeters: kSearchTabRadiusMeters,
  surface: kSearchSurface,
);
const shopsDiscoveryParams = DiscoveryQueryParams(
  vendorKind: 'SHOP',
  radiusMeters: kPremiumDefaultRadiusMeters,
  limit: kDiscoveryPageLimit,
);
const topRatedDiscoveryParams = DiscoveryQueryParams(
  sortBy: 'topRated',
  limit: kDiscoveryPageLimit,
);

final searchTrendingProvider = FutureProvider<List<SearchTrendingTag>>((
  ref,
) async {
  if (!AppConfig.useApi) {
    return SearchMockData.trending;
  }
  await awaitResolvedCoordinates(ref);
  final coordinates = ref.watch(currentCoordinatesProvider);
  final tags = await ref
      .watch(discoveryRepositoryProvider)
      .trending(
        lat: coordinates.latitude,
        lng: coordinates.longitude,
        radiusMeters: ref.watch(discoveryRadiusProvider),
      );
  return tags
      .map((tag) => SearchTrendingTag(label: tag.label, query: tag.query))
      .toList();
});
