import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../profile/application/profile_provider.dart';

/// Free-floating text on a story; x and y are its centre as fractions of the
/// story's width and height.
class StoryOverlay {
  StoryOverlay.fromJson(Map<String, dynamic> json)
    : text = json['text'] as String? ?? '',
      x = (json['x'] as num? ?? 0.5).toDouble(),
      y = (json['y'] as num? ?? 0.5).toDouble(),
      scale = (json['scale'] as num? ?? 1).toDouble(),
      rotation = (json['rotation'] as num? ?? 0).toDouble(),
      color = _hexColor(json['color'] as String?);

  final String text;
  final double x;
  final double y;
  final double scale;
  final double rotation;
  final Color color;

  static Color _hexColor(String? hex) {
    final value = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
    return value == null ? Colors.white : Color(0xFF000000 | value);
  }
}

class Story {
  Story.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String? ?? '',
      isImage = json['type'] == 'image',
      isVideo = json['type'] == 'video',
      videoUrl = ApiUrlResolver.resolve(json['videoUrl'] as String?) ?? '',
      videoDuration = Duration(
        milliseconds: (json['videoDurationMs'] as num?)?.toInt() ?? 30000,
      ),
      text = json['text'] as String? ?? '',
      overlays = [
        for (final o in json['overlays'] as List<dynamic>? ?? const [])
          StoryOverlay.fromJson(o as Map<String, dynamic>),
      ],
      color = _color(json['bgColor'] as String?),
      createdAt = DateTime.tryParse(json['createdAt'] as String? ?? ''),
      imageUrl = ApiUrlResolver.resolve(json['imageUrl'] as String?) ?? '';

  final String id;
  final bool isImage;
  final bool isVideo;
  final String videoUrl;
  final Duration videoDuration;
  final String text;
  final List<StoryOverlay> overlays;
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
      // Debug builds only: sample stories so the strip and viewer can be judged.
      // Never on Following: samples there would read as followed shops.
      if (kDebugMode && !following && shops.isEmpty) return _demoStories();
      _prefetchPhotos(shops);
      return shops;
    });

List<ShopStories> _demoStories() {
  String photo(String seed) => 'https://picsum.photos/seed/$seed/720/1280';
  Map<String, dynamic> image(String id, String seed, String caption) => {
    'id': id,
    'type': 'image',
    'text': caption,
    'imageUrl': photo(seed),
    'createdAt': DateTime.now()
        .subtract(const Duration(hours: 2))
        .toIso8601String(),
  };
  Map<String, dynamic> text(String id, String words, String color) => {
    'id': id,
    'type': 'text',
    'text': words,
    'bgColor': color,
    'createdAt': DateTime.now()
        .subtract(const Duration(minutes: 40))
        .toIso8601String(),
  };
  Map<String, dynamic> shop(
    String id,
    String name,
    List<Map<String, dynamic>> s,
  ) => {
    'vendorId': id,
    'vendorName': name,
    'imageUrl': 'https://picsum.photos/seed/avatar-$id/200/200',
    'stories': s,
  };
  return [
    for (final item in [
      shop('demo-1', 'Sharma Sweets', [
        image('d1a', 'sweets1', 'Fresh jalebi, hot and ready'),
        text('d1b', 'Diwali boxes now open for booking', '#9A3412'),
      ]),
      shop('demo-2', 'Fresh Mart', [
        image('d2a', 'veg1', 'Farm vegetables just arrived'),
      ]),
      shop('demo-3', 'Patel Hardware', [
        text('d3a', 'Flat 20% off on paints this week', '#12184A'),
        image('d3b', 'tools1', ''),
      ]),
      shop('demo-4', 'Mishra Bhojanalaya', [
        image('d4a', 'food1', "Today's thali"),
      ]),
      shop('demo-5', 'City Pharmacy', [
        text('d5a', 'Open till midnight, all week', '#134E4A'),
      ]),
    ])
      ShopStories.fromJson(item),
  ];
}
