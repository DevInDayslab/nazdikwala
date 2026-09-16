import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class MasterProductRequestRepository {
  MasterProductRequestRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> create({
    required String name,
    required String description,
    required int mrpMinor,
    String? imageUrl,
    String? categorySlug,
  }) async {
    await _apiClient.postJson(
      '/v1/master-product-requests',
      body: {
        'name': name,
        'description': description,
        'mrpMinor': mrpMinor,
        'imageUrl': ?imageUrl,
        'categorySlug': ?categorySlug,
      },
    );
  }
}

final masterProductRequestRepositoryProvider =
    Provider<MasterProductRequestRepository>((ref) {
  return MasterProductRequestRepository(ref.watch(apiClientProvider));
});
