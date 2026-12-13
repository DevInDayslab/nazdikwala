import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/media/picked_image.dart';
import '../../../core/network/api_client.dart';
import 'listing_models.dart';

/// 1920 px JPEG with all metadata removed: phone photos carry the GPS spot
/// where they were taken, which must not travel with a public ad.
Uint8List prepareListingPhoto(Uint8List original) {
  final decoded = img.decodeImage(original);
  if (decoded == null) throw const FormatException('Could not read this photo');
  final resized = limitMaxSide(decoded, 1920)..exif = img.ExifData();
  return img.encodeJpg(resized, quality: 82);
}

typedef BlockedUser = ({String userId, String name, String? imageUrl});

class MarketplaceRepository {
  MarketplaceRepository(this._api);

  final ApiClient _api;

  List<Listing> _list(Map<String, dynamic> body) =>
      (body['data'] as List<dynamic>? ?? [])
          .map((item) => Listing.fromJson(item as Map<String, dynamic>))
          .toList();

  Future<List<Listing>> feed(
    ListingFilter filter, {
    required double lat,
    required double lng,
  }) async => _list(
    await _api.getJson(
      '/v1/listings',
      queryParameters: {
        ...filter.toQuery(),
        'lat': lat,
        'lng': lng,
        'limit': 50,
      },
    ),
  );

  Future<Listing> get(String idOrCode) async =>
      Listing.fromJson(await _api.getJson('/v1/listings/$idOrCode'));

  Future<List<Listing>> mine() async =>
      _list(await _api.getJson('/v1/me/listings'));

  Future<bool> termsAccepted() async =>
      (await _api.getJson('/v1/marketplace/me'))['termsAccepted'] == true;

  Future<void> acceptTerms() => _api.postJson('/v1/marketplace/terms/accept');

  /// Compresses, uploads and returns the photo's asset id.
  Future<String> uploadPhoto(XFile photo) async {
    final original = await File(photo.path).readAsBytes();
    final bytes = await Isolate.run(() => prepareListingPhoto(original));
    const type = 'image/jpeg';
    final intent = await _api.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': 'listing_image',
        'contentType': type,
        'byteSize': bytes.length,
      },
    );
    final uploadUrl = intent['uploadUrl'] as String;
    final asset = await _api.putBytes(
      uploadUrl,
      bytes: bytes,
      contentType: type,
    );
    return (intent['assetId'] ?? asset['id'] ?? asset['assetId']) as String;
  }

  Future<Listing> create(Map<String, dynamic> body) async =>
      Listing.fromJson(await _api.postJson('/v1/listings', body: body));

  Future<Listing> update(String id, Map<String, dynamic> body) async =>
      Listing.fromJson(await _api.patchJson('/v1/listings/$id', body: body));

  Future<void> delete(String id) => _api.deleteJson('/v1/listings/$id');

  /// Returns the id of the one thread with this listing's seller.
  Future<String> startChat(String listingId) async =>
      (await _api.postJson(
            '/v1/p2p-chats/start',
            body: {'listingId': listingId},
          ))['id']
          as String;

  Future<List<BlockedUser>> blocked() async =>
      ((await _api.getJson('/v1/me/blocked-users'))['data'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map(
            (json) => (
              userId: json['userId'] as String,
              name: json['name'] as String,
              imageUrl: json['imageUrl'] as String?,
            ),
          )
          .toList();

  Future<void> block(String userId) => _api.postJson('/v1/users/$userId/block');

  Future<void> unblock(String userId) =>
      _api.deleteJson('/v1/users/$userId/block');

  Future<void> report({
    String? listingId,
    String? conversationId,
    required String reason,
  }) => _api.postJson(
    '/v1/marketplace/reports',
    body: {
      'listingId': ?listingId,
      'conversationId': ?conversationId,
      'reason': reason,
    },
  );
}

final marketplaceRepositoryProvider = Provider<MarketplaceRepository>(
  (ref) => MarketplaceRepository(ref.watch(apiClientProvider)),
);

class ListingFilterNotifier extends Notifier<ListingFilter> {
  @override
  ListingFilter build() => const ListingFilter();

  void set(ListingFilter filter) => state = filter;

  void category(String? value) => state = state.withCategory(value);

  void search(String value) => state = state.withQuery(value);
}

final listingFilterProvider =
    NotifierProvider<ListingFilterNotifier, ListingFilter>(
      ListingFilterNotifier.new,
    );

final listingFeedProvider = FutureProvider.autoDispose<List<Listing>>((ref) {
  final here = ref.watch(currentCoordinatesProvider);
  return ref
      .watch(marketplaceRepositoryProvider)
      .feed(
        ref.watch(listingFilterProvider),
        lat: here.latitude,
        lng: here.longitude,
      );
});

final listingDetailProvider = FutureProvider.autoDispose
    .family<Listing, String>(
      (ref, id) => ref.watch(marketplaceRepositoryProvider).get(id),
    );

final myListingsProvider = FutureProvider.autoDispose<List<Listing>>(
  (ref) => ref.watch(marketplaceRepositoryProvider).mine(),
);

final blockedUsersProvider = FutureProvider.autoDispose<List<BlockedUser>>(
  (ref) => ref.watch(marketplaceRepositoryProvider).blocked(),
);
