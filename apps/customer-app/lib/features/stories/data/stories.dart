import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../profile/application/profile_provider.dart';

class Story {
  Story.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String? ?? '',
      isImage = json['type'] == 'image',
      isVideo = json['type'] == 'video',
      videoUrl = ApiUrlResolver.resolve(json['videoUrl'] as String?) ?? '',
      text = json['text'] as String? ?? '',
      color = _color(json['bgColor'] as String?),
      createdAt = DateTime.tryParse(json['createdAt'] as String? ?? ''),
      imageUrl = ApiUrlResolver.resolve(json['imageUrl'] as String?) ?? '';

  final String id;
  final bool isImage;
  final bool isVideo;
  final String videoUrl;
  final String text;
  final Color color;
  final String imageUrl;
  final DateTime? createdAt;

  /// "5m" or "3h": stories never live past a day.
  String get age {
    final posted = createdAt;
    if (posted == null) return '';
    final since = DateTime.now().difference(posted);
    if (since.inMinutes < 1) return 'now';
    return since.inHours < 1 ? '${since.inMinutes}m' : '${since.inHours}h';
  }

  static Color _color(String? hex) {
    final value = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
    return Color(0xFF000000 | (value ?? 0x12184A));
  }
}

/// One shop's live stories, oldest first.
class ShopStories {
  ShopStories.fromJson(Map<String, dynamic> json)
    : vendorId = json['vendorId'] as String? ?? '',
      vendorName = json['vendorName'] as String? ?? 'Shop',
      imageUrl = ApiUrlResolver.resolve(json['imageUrl'] as String?),
      stories = [
        for (final item in json['stories'] as List<dynamic>? ?? const [])
          Story.fromJson(item as Map<String, dynamic>),
      ];

  final String vendorId;
  final String vendorName;
  final String? imageUrl;
  final List<Story> stories;
}

/// `true` for the user's favourite shops, `false` for shops around them.
/// Downloads story photos into the cache the viewer reads, so they open
/// without a spinner. Capped to keep mobile data use small.
void _prefetchPhotos(List<ShopStories> shops) {
  final urls = [
    for (final shop in shops)
      for (final story in shop.stories)
        if (story.isImage) story.imageUrl,
  ].take(12);
  for (final url in urls) {
    // A failed prefetch only means the viewer downloads it itself.
    DefaultCacheManager().getSingleFile(url).then((_) {}, onError: (_) {});
  }
}

final storiesProvider = FutureProvider.autoDispose
    .family<List<ShopStories>, bool>((ref, following) async {
      final query = <String, dynamic>{};
      if (following) {
        // Hearting or unhearting a shop changes who is followed.
        ref.watch(
          profileProvider.select((profile) => profile.favorites.length),
        );
        query['following'] = 'true';
      } else {
        await awaitResolvedCoordinates(ref);
        final geo = ref.watch(currentCoordinatesProvider);
        query
          ..['lat'] = geo.latitude
          ..['lng'] = geo.longitude
          ..['radiusMeters'] = clientDiscoveryRadius(
            isPremium: ref.watch(isPremiumProvider),
            premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
          );
      }
      final body = await ref
          .watch(apiClientProvider)
          .getJson('/v1/stories', queryParameters: query);
      final shops = [
        for (final item in body['data'] as List<dynamic>? ?? const [])
          ShopStories.fromJson(item as Map<String, dynamic>),
      ];
      _prefetchPhotos(shops);
      return shops;
    });
