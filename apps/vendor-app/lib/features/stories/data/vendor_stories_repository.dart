import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'story_overlay.dart';

/// Backgrounds a text story can sit on. All keep white text readable.
const storyColors = <Color>[
  Color(0xFF12184A), // brand navy
  Color(0xFF9A3412), // burnt orange
  Color(0xFF134E4A), // deep teal
  Color(0xFF3B1F6E), // plum
  Color(0xFF7A1F3D), // wine
  Color(0xFF1C1C22), // ink
];

String storyColorHex(Color color) =>
    '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Color storyColorFrom(String? hex) {
  final value = int.tryParse((hex ?? '').replaceFirst('#', ''), radix: 16);
  return value == null ? storyColors.first : Color(0xFF000000 | value);
}

class VendorStoriesRepository {
  VendorStoriesRepository(this._api);

  final ApiClient _api;

  Future<List<Map<String, dynamic>>> list() async {
    final body = await _api.getJson('/v1/vendors/me/stories');
    return (body['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
  }

  Future<void> postText(
    String text,
    Color color,
    List<StoryOverlay> overlays,
  ) => _api.postJson(
    '/v1/vendors/me/stories',
    body: {
      'type': 'text',
      'text': text,
      'bgColor': storyColorHex(color),
      'overlays': [for (final o in overlays) o.toJson()],
    },
  );

  Future<void> postImage(
    String imageUrl,
    String caption,
    List<StoryOverlay> overlays,
  ) => _api.postJson(
    '/v1/vendors/me/stories',
    body: {
      'type': 'image',
      'imageUrl': imageUrl,
      if (caption.isNotEmpty) 'text': caption,
      if (overlays.isNotEmpty)
        'overlays': [for (final o in overlays) o.toJson()],
    },
  );

  Future<void> postVideo(
    String videoUrl,
    String caption,
    List<StoryOverlay> overlays, {
    int? durationMs,
  }) => _api.postJson(
    '/v1/vendors/me/stories',
    body: {
      'type': 'video',
      'videoUrl': videoUrl,
      'durationMs': ?durationMs,
      if (caption.isNotEmpty) 'text': caption,
      if (overlays.isNotEmpty)
        'overlays': [for (final o in overlays) o.toJson()],
    },
  );

  Future<void> delete(String id) =>
      _api.deleteJson('/v1/vendors/me/stories/$id');
}

final vendorStoriesRepositoryProvider = Provider<VendorStoriesRepository>(
  (ref) => VendorStoriesRepository(ref.watch(apiClientProvider)),
);

final vendorStoriesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) => ref.watch(vendorStoriesRepositoryProvider).list(),
    );
