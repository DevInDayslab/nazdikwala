import '../../../core/network/api_client.dart';
import '../data/catalog_models.dart';
import '../repository/catalog_repository.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<VendorStorefront> getStorefront(
    String vendorId, {
    double? lat,
    double? lng,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId/storefront',
      queryParameters: {
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
      },
    );
    return VendorStorefront.fromJson(body);
  }

  @override
  Future<VendorCatalogue> getCatalogue(
    String vendorId, {
    int limit = 50,
    String? cursor,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId/catalogue',
      queryParameters: {
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
      },
    );
    return VendorCatalogue.fromJson(body);
  }

  @override
  Future<VendorServiceCatalogue> getVendorServices(
    String vendorId, {
    int limit = 50,
    String? cursor,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/vendors/$vendorId/services',
      queryParameters: {
        'limit': limit,
        if (cursor != null) 'cursor': cursor,
      },
    );
    return VendorServiceCatalogue.fromJson(body);
  }

  @override
  Future<ProductDetailResponse> getProduct(String productId) async {
    final body = await _apiClient.getJson('/v1/products/$productId');
    return ProductDetailResponse.fromJson(body);
  }
}
