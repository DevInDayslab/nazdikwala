import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';

/// A carousel promo managed from the admin panel.
class HomePromo {
  const HomePromo({
    required this.title,
    required this.imageUrl,
    required this.background,
    this.link,
  });

  factory HomePromo.fromJson(Map<String, dynamic> json) {
    final hex = (json['backgroundColor'] as String? ?? '').replaceAll('#', '');
    return HomePromo(
      title: json['title'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      background: Color(0xFF000000 | (int.tryParse(hex, radix: 16) ?? 0)),
      link: json['link'] as String?,
    );
  }

  final String title;
  final String imageUrl;
  final Color background;

  /// A screen in the app, or null for a picture that opens nothing.
  final String? link;
}

/// Empty when nothing is set up or the request fails: the carousel then shows
/// the promos built into the app.
final homePromosProvider = FutureProvider<List<HomePromo>>((ref) async {
  if (!AppConfig.useApi) return const [];
  final body = await ref.watch(apiClientProvider).getJson('/v1/home-banners');
  return [
    for (final item in body['data'] as List<dynamic>? ?? const [])
      HomePromo.fromJson(item as Map<String, dynamic>),
  ].where((promo) => promo.imageUrl.isNotEmpty).toList();
});
