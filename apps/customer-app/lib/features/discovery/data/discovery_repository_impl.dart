import '../../../core/network/api_client.dart';
import '../data/discovery_models.dart';
import '../repository/discovery_repository.dart';

class DiscoveryRepositoryImpl implements DiscoveryRepository {
  DiscoveryRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<DiscoveryCategory>> listCategories({String? vendorKind}) async {
    final body = await _apiClient.getJson(
      '/v1/categories',
      queryParameters: {
        'vendorKind': ?vendorKind,
      },
    );

    return (body['data'] as List<dynamic>? ?? [])
        .map((item) => DiscoveryCategory.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<DiscoveryResult> discover(DiscoveryQuery query) async {
    final body = await _apiClient.getJson(
      '/v1/discovery',
      queryParameters: query.toQueryParameters(),
    );
    return DiscoveryResult.fromJson(body);
  }

  @override
  Future<DiscoveryVendor> getVendor(
    String vendorId, {
    double? lat,
    double? lng,
  }) async {
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(vendorId);

    if (!isUuid) {
      return getVendorByCode(vendorId, lat: lat, lng: lng);
    }

    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId',
      queryParameters: {
        'lat': ?lat,
        'lng': ?lng,
      },
    );
    return DiscoveryVendor.fromJson(body);
  }

  @override
  Future<DiscoveryVendor> getVendorByCode(
    String nazdikwalaId, {
    double? lat,
    double? lng,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/by-code/$nazdikwalaId',
      queryParameters: {
        'lat': ?lat,
        'lng': ?lng,
      },
    );
    return DiscoveryVendor.fromJson(body);
  }

  @override
  Future<List<DiscoveryProduct>> getVendorProducts(
    String vendorId, {
    int? limit,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId/products',
      queryParameters: {
        if (limit != null) 'limit': limit,
      },
    );
    return (body['data'] as List<dynamic>? ?? [])
        .map((item) => DiscoveryProduct.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SearchResult> search(
    String query, {
    int limit = 100,
    double? lat,
    double? lng,
    int radiusMeters = 50000,
    String? surface,
  }) async {
    if (lat == null || lng == null) {
      throw ArgumentError(
        'lat and lng are required for discovery search',
      );
    }

    final discovery = await discover(
      DiscoveryQuery(
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
        query: query,
        limit: limit,
        surface: surface,
      ),
    );
    return SearchResult.fromDiscovery(discovery);
  }

  @override
  Future<List<DiscoveryTrendingTag>> trending({
    required double lat,
    required double lng,
    int radiusMeters = 5000,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/discovery/trending',
      queryParameters: {
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
      },
    );
    return (body['tags'] as List<dynamic>? ?? [])
        .map((item) => DiscoveryTrendingTag.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
