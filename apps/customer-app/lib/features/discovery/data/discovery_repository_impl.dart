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
        if (vendorKind != null) 'vendorKind': vendorKind,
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
    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId',
      queryParameters: {
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      },
    );
    return DiscoveryVendor.fromJson(body);
  }

  @override
  Future<List<DiscoveryProduct>> getVendorProducts(String vendorId) async {
    final body = await _apiClient.getJson('/v1/vendors/$vendorId/products');
    return (body['data'] as List<dynamic>? ?? [])
        .map((item) => DiscoveryProduct.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SearchResult> search(
    String query, {
    int limit = 20,
    double? lat,
    double? lng,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/search',
      queryParameters: {
        'q': query,
        'limit': limit,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      },
    );

    return SearchResult.fromJson(body['data'] as Map<String, dynamic>? ?? {});
  }
}
