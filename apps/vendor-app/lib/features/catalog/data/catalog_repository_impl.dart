import '../../../core/network/api_client.dart';
import '../domain/vendor_product.dart';

class CatalogRepositoryImpl {
  CatalogRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<({List<VendorProduct> products, List<CatalogSection> sections})>
  listProducts() async {
    final body = await _apiClient.getJson('/v1/vendors/me/products');
    final data = body['data'] as List<dynamic>? ?? [];
    final sections = body['sections'] as List<dynamic>? ?? [];
    return (
      products: data
          .map((item) => VendorProduct.fromJson(item as Map<String, dynamic>))
          .toList(),
      sections: sections
          .map((item) => CatalogSection.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<VendorProduct> createProduct(Map<String, dynamic> body) async {
    final response = await _apiClient.postJson(
      '/v1/vendors/me/products',
      body: body,
    );
    return VendorProduct.fromJson(response);
  }

  Future<VendorProduct> updateProduct(
    String productId,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/products/$productId',
      body: body,
    );
    return VendorProduct.fromJson(response);
  }

  Future<VendorProduct> updateAvailability(
    String productId,
    bool available,
  ) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/products/$productId/availability',
      body: {'isAvailable': available},
    );
    return VendorProduct.fromJson(response);
  }

  Future<VendorProduct> updateInventory(
    String productId,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/products/$productId/inventory',
      body: body,
    );
    return VendorProduct.fromJson(response);
  }

  Future<void> deleteProduct(String productId) async {
    await _apiClient.deleteJson('/v1/vendors/me/products/$productId');
  }

  Future<CatalogSection> createSection(
    String name, {
    String? imageUrl,
  }) async {
    final response = await _apiClient.postJson(
      '/v1/vendors/me/catalog-sections',
      body: {
        'name': name,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
      },
    );
    return CatalogSection.fromJson(response);
  }

  Future<CatalogSection> updateSection(
    String sectionId,
    Map<String, dynamic> body,
  ) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/catalog-sections/$sectionId',
      body: body,
    );
    return CatalogSection.fromJson(response);
  }

  Future<void> reorderSections(List<String> sectionIds) async {
    await _apiClient.putJson(
      '/v1/vendors/me/catalog-sections/order',
      body: {'sectionIds': sectionIds},
    );
  }

  Future<void> deleteSection(String sectionId) async {
    await _apiClient.deleteJson('/v1/vendors/me/catalog-sections/$sectionId');
  }

  Future<List<MasterProductHit>> searchMaster(String query) async {
    final body = await _apiClient.getJson(
      '/v1/master-products/search',
      queryParameters: {'q': query},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => MasterProductHit.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<({List<String> filters, List<MasterProductHit> items})> listMaster({
    required String categorySlug,
    String? q,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/master-products',
      queryParameters: {
        'categorySlug': categorySlug,
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      },
    );
    final filters = (body['filters'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();
    final data = body['data'] as List<dynamic>? ?? [];
    return (
      filters: filters,
      items: data
          .map(
            (item) => MasterProductHit.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  Future<Map<String, dynamic>> createService(Map<String, dynamic> body) {
    return _apiClient.postJson('/v1/vendors/me/services', body: body);
  }
}
