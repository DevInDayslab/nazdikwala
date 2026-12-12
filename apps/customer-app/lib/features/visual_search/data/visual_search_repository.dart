import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class VisualSearchMatch {
  const VisualSearchMatch({
    required this.productId,
    required this.vendorId,
    required this.name,
    required this.confidence,
    this.imageUrl,
    this.isSponsored = false,
  });

  final String productId;
  final String vendorId;
  final String name;
  final double confidence;
  final String? imageUrl;
  final bool isSponsored;

  factory VisualSearchMatch.fromJson(Map<String, dynamic> json) {
    return VisualSearchMatch(
      productId: json['productId'] as String,
      vendorId: json['vendorId'] as String,
      name: json['name'] as String,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0,
      imageUrl: json['imageUrl'] as String?,
      isSponsored: json['isSponsored'] as bool? ?? false,
    );
  }
}

class VisualSearchResult {
  const VisualSearchResult({
    required this.matches,
    this.message,
    this.providerAvailable = true,
  });

  final List<VisualSearchMatch> matches;
  final String? message;
  final bool providerAvailable;

  factory VisualSearchResult.fromJson(Map<String, dynamic> json) {
    final data = json['matches'] as List<dynamic>? ?? [];
    return VisualSearchResult(
      matches: data
          .map(
            (item) => VisualSearchMatch.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
      message: json['message'] as String?,
      providerAvailable: json['providerAvailable'] as bool? ?? true,
    );
  }
}

class VisualSearchRepository {
  VisualSearchRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<String> uploadImage({
    required List<int> bytes,
    required String contentType,
  }) async {
    final intent = await _apiClient.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': 'visual_search',
        'contentType': contentType,
        'byteSize': bytes.length,
      },
    );
    final assetId = intent['assetId'] as String;
    final uploadUrl = intent['uploadUrl'] as String;
    await _apiClient.putBytes(
      uploadUrl,
      bytes: bytes,
      contentType: contentType,
    );
    return assetId;
  }

  Future<VisualSearchResult> identify({
    required String imageAssetId,
    required double lat,
    required double lng,
    int radiusMeters = 5000,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/visual-search/identify',
      body: {
        'imageAssetId': imageAssetId,
        'lat': lat,
        'lng': lng,
        'radiusMeters': radiusMeters,
      },
    );
    return VisualSearchResult.fromJson(body);
  }
}

final visualSearchRepositoryProvider = Provider<VisualSearchRepository>((ref) {
  return VisualSearchRepository(ref.watch(apiClientProvider));
});
