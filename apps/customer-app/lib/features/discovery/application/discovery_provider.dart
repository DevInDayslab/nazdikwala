import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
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
    final query = ref.watch(discoveryQueryProvider(params));
    return ref.watch(discoveryRepositoryProvider).discover(query);
  },
);

final vendorDetailProvider = FutureProvider.family<DiscoveryVendor, String>(
  (ref, vendorId) async {
    final coordinates = ref.watch(currentCoordinatesProvider);
    return ref.watch(discoveryRepositoryProvider).getVendor(
          vendorId,
          lat: coordinates.latitude,
          lng: coordinates.longitude,
        );
  },
);

final vendorProductsProvider =
    FutureProvider.family<List<DiscoveryProduct>, String>(
  (ref, vendorId) {
    return ref.watch(discoveryRepositoryProvider).getVendorProducts(vendorId);
  },
);

final searchResultsProvider = FutureProvider.family<SearchResult, String>(
  (ref, query) async {
    if (!AppConfig.useApi || query.trim().isEmpty) {
      return const SearchResult();
    }
    final coordinates = ref.watch(currentCoordinatesProvider);
    return ref.watch(discoveryRepositoryProvider).search(
          query,
          lat: coordinates.latitude,
          lng: coordinates.longitude,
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
    this.limit = 10,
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
  final int limit;
  final String? cursor;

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
    limit,
    cursor,
  );
}

const homeDiscoveryParams = DiscoveryQueryParams(limit: 10);
const shopsDiscoveryParams = DiscoveryQueryParams(limit: 20);
const topRatedDiscoveryParams = DiscoveryQueryParams(
  sortBy: 'topRated',
  limit: 10,
);
