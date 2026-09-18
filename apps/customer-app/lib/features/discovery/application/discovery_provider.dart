import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../search/data/search_mock_data.dart';
import '../../search/data/search_models.dart';
import '../data/discovery_models.dart';
import '../data/discovery_repository_impl.dart';
import '../repository/discovery_repository.dart';

final discoveryRepositoryProvider = Provider<DiscoveryRepository>((ref) {
  return DiscoveryRepositoryImpl(ref.watch(apiClientProvider));
});

final discoveryCategoriesProvider =
    FutureProvider.family<List<DiscoveryCategory>, String?>(
  (ref, vendorKind) async {
    if (!AppConfig.useApi) {
      return const [];
    }
    return ref.watch(discoveryRepositoryProvider).listCategories(
          vendorKind: vendorKind,
        );
  },
);

final discoveryQueryProvider =
    Provider.family<DiscoveryQuery, DiscoveryQueryParams>(
  (ref, params) {
    final coordinates = ref.watch(currentCoordinatesProvider);
    return DiscoveryQuery(
      lat: coordinates.latitude,
      lng: coordinates.longitude,
      radiusMeters: params.radiusMeters,
      query: params.query,
      category: params.category,
      vendorKind: params.vendorKind,
      openNow: params.openNow,
      lateNight: params.lateNight,
      minRating: params.minRating,
      sortBy: params.sortBy,
      surface: params.surface,
      limit: params.limit,
      cursor: params.cursor,
    );
  },
);

final discoveryResultProvider =
    FutureProvider.family<DiscoveryResult, DiscoveryQueryParams>(
  (ref, params) async {
    if (!AppConfig.useApi) {
      return const DiscoveryResult();
    }
    await awaitResolvedCoordinates(ref);
    final query = ref.watch(discoveryQueryProvider(params));
    return ref.watch(discoveryRepositoryProvider).discover(query);
  },
);

final vendorDetailProvider = FutureProvider.family<DiscoveryVendor, String>(
  (ref, vendorId) async {
    await awaitResolvedCoordinates(ref);
    final coordinates = ref.watch(currentCoordinatesProvider);
    return ref.watch(discoveryRepositoryProvider).getVendor(
          vendorId,
          lat: coordinates.latitude,
          lng: coordinates.longitude,
        );
  },
);

const kVendorProductsPreviewLimit = 10;

final vendorProductsProvider =
    FutureProvider.family<List<DiscoveryProduct>, String>(
  (ref, vendorId) {
    return ref.watch(discoveryRepositoryProvider).getVendorProducts(
          vendorId,
          limit: kVendorProductsPreviewLimit,
        );
  },
);

const kDiscoveryPageLimit = 100;
const kSearchPageLimit = 20;
const kSearchRadiusMeters = 50000;
const kSearchTabRadiusMeters = 5000;
const kSearchSurface = 'search';

final searchResultsProvider = FutureProvider.family<SearchResult, String>(
  (ref, query) async {
    final trimmed = query.trim();
    if (!AppConfig.useApi || trimmed.isEmpty) {
      return const SearchResult();
    }
    final coordinates = ref.watch(currentCoordinatesProvider);
    return ref.watch(discoveryRepositoryProvider).search(
          trimmed,
          lat: coordinates.latitude,
          lng: coordinates.longitude,
          radiusMeters: kSearchRadiusMeters,
          limit: kSearchPageLimit,
        );
  },
);

final searchTabResultsProvider = FutureProvider.family<SearchResult, String>(
  (ref, query) async {
    final trimmed = query.trim();
    if (!AppConfig.useApi || trimmed.isEmpty) {
      return const SearchResult();
    }
    final coordinates = ref.watch(currentCoordinatesProvider);
    return ref.watch(discoveryRepositoryProvider).search(
          trimmed,
          lat: coordinates.latitude,
          lng: coordinates.longitude,
          radiusMeters: kSearchTabRadiusMeters,
          limit: kDiscoveryPageLimit,
          surface: kSearchSurface,
        );
  },
);

class DiscoveryQueryParams {
  const DiscoveryQueryParams({
    this.radiusMeters = 5000,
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
  defaultValue: 5000,
);

const homeDiscoveryParams = DiscoveryQueryParams(
  limit: kDiscoveryPageLimit,
  radiusMeters: kHomeDiscoveryRadiusMeters,
);

Future<void> refreshDiscovery(
  WidgetRef ref, {
  DiscoveryQueryParams params = homeDiscoveryParams,
}) {
  ref.invalidate(discoveryResultProvider);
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
  radiusMeters: 50000,
  limit: kDiscoveryPageLimit,
);
const topRatedDiscoveryParams = DiscoveryQueryParams(
  sortBy: 'topRated',
  limit: kDiscoveryPageLimit,
);

final searchTrendingProvider = FutureProvider<List<SearchTrendingTag>>((ref) async {
  if (!AppConfig.useApi) {
    return SearchMockData.trending;
  }
  await awaitResolvedCoordinates(ref);
  final coordinates = ref.watch(currentCoordinatesProvider);
  final tags = await ref.watch(discoveryRepositoryProvider).trending(
        lat: coordinates.latitude,
        lng: coordinates.longitude,
        radiusMeters: shopsDiscoveryParams.radiusMeters,
      );
  return tags
      .map((tag) => SearchTrendingTag(label: tag.label, query: tag.query))
      .toList();
});
