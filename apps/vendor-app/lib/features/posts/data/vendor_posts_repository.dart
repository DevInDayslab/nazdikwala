import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class VendorPostsRepository {
  VendorPostsRepository(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> list() async {
    final body = await _api.getJson('/v1/vendors/me/posts');
    return (body['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
  }

  Future<void> create(String caption, List<String> imageUrls) => _api.postJson(
    '/v1/vendors/me/posts',
    body: {'caption': caption, 'imageUrls': imageUrls},
  );

  Future<void> delete(String id) => _api.deleteJson('/v1/vendors/me/posts/$id');
}

final vendorPostsRepositoryProvider = Provider<VendorPostsRepository>(
  (ref) => VendorPostsRepository(ref.watch(apiClientProvider)),
);

final vendorPostsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(vendorPostsRepositoryProvider).list(),
    );
