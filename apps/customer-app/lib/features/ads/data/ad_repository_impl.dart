import '../../../core/network/api_client.dart';
import '../domain/ad_placement.dart';

abstract class AdRepository {
  Future<List<AdPlacement>> getHomePlacements({
    double? lat,
    double? lng,
    String? categoryId,
  });

  Future<List<AdPlacement>> getSearchPlacements({
    double? lat,
    double? lng,
    String? query,
    String? categoryId,
  });

  Future<List<AdPlacement>> getCategoryPlacements({
    double? lat,
    double? lng,
    String? categoryId,
    String? category,
  });

  Future<void> recordImpression(String adId);
  Future<void> recordClick(String adId);
}

class AdRepositoryImpl implements AdRepository {
  AdRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<AdPlacement>> getHomePlacements({
    double? lat,
    double? lng,
    String? categoryId,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/ads/placements/home',
      queryParameters: {
        'lat': ?lat,
        'lng': ?lng,
        'categoryId': ?categoryId,
        'designed': '1',
      },
    );
    return _parsePlacements(body);
  }

  @override
  Future<List<AdPlacement>> getSearchPlacements({
    double? lat,
    double? lng,
    String? query,
    String? categoryId,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/ads/placements/search',
      queryParameters: {
        'lat': ?lat,
        'lng': ?lng,
        if (query != null && query.isNotEmpty) 'query': query,
        'categoryId': ?categoryId,
      },
    );
    return _parsePlacements(body);
  }

  @override
  Future<List<AdPlacement>> getCategoryPlacements({
    double? lat,
    double? lng,
    String? categoryId,
    String? category,
  }) async {
    final body = await _apiClient.getJson(
      '/v1/ads/placements/category',
      queryParameters: {
        'lat': ?lat,
        'lng': ?lng,
        'categoryId': ?categoryId,
        'category': ?category,
      },
    );
    return _parsePlacements(body);
  }

  @override
  Future<void> recordImpression(String adId) async {
    await _apiClient.postJson('/v1/ads/$adId/impression');
  }

  @override
  Future<void> recordClick(String adId) async {
    await _apiClient.postJson('/v1/ads/$adId/click');
  }

  List<AdPlacement> _parsePlacements(Map<String, dynamic> body) {
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => AdPlacement.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
