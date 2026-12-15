import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/geo_distance.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../profile/application/profile_provider.dart';

/// The shop a post belongs to.
class PostShop {
  const PostShop({
    required this.id,
    required this.name,
    this.imageUrl,
    this.category,
  });

  factory PostShop.fromJson(Map<String, dynamic> json) => PostShop(
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    imageUrl: ApiUrlResolver.resolve(json['imageUrl'] as String?),
    category: json['category'] as String?,
  );

  final String id;
  final String name;
  final String? imageUrl;
  final String? category;
}

/// A shop's post: a caption and one or more photos, with one like state.
class ExplorePost {
  const ExplorePost({
    required this.id,
    required this.shop,
    required this.caption,
    required this.images,
    required this.createdAt,
    this.likeCount = 0,
    this.liked = false,
    this.isLocal = false,
    this.distanceLabel,
  });

  factory ExplorePost.fromJson(Map<String, dynamic> json) => ExplorePost(
    id: json['id'] as String? ?? '',
    shop: PostShop.fromJson(json['vendor'] as Map<String, dynamic>? ?? {}),
    caption: json['caption'] as String? ?? '',
    images: [
      for (final url in json['imageUrls'] as List<dynamic>? ?? const [])
        if (ApiUrlResolver.resolve(url as String?) case final resolved?)
          resolved,
    ],
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    likeCount: json['likeCount'] as int? ?? 0,
    liked: json['liked'] as bool? ?? false,
    distanceLabel: switch (json['distanceMeters']) {
      final num meters => formatDistanceMeters(meters.toDouble()),
      _ => null,
    },
  );

  final String id;
  final PostShop shop;
  final String caption;
  final List<String> images;
  final DateTime? createdAt;
  final int likeCount;
  final bool liked;

  /// "100+ m", "1.2 km"; null when the phone's position is unknown.
  final String? distanceLabel;

  /// Built on the phone (sample or product-based), so it has no server like
  /// or public link.
  final bool isLocal;

  /// "5m", "3h", "2d", "1w".
  String? get age {
    final at = createdAt;
    if (at == null) return null;
    final since = DateTime.now().difference(at);
    if (since.inMinutes < 1) return 'now';
    if (since.inHours < 1) return '${since.inMinutes}m';
    if (since.inDays < 1) return '${since.inHours}h';
    if (since.inDays < 7) return '${since.inDays}d';
    return '${since.inDays ~/ 7}w';
  }
}

/// Likes the user changed this session, per post. One entry per post, so the
/// heart is the same for every photo in its carousel.
class PostLikesNotifier extends Notifier<Map<String, bool>> {
  /// Posts liked this session, so Saved can show them straight away, even
  /// ones built on the phone that the server does not know.
  final seen = <String, ExplorePost>{};

  @override
  Map<String, bool> build() => const {};

  bool isLiked(ExplorePost post) => state[post.id] ?? post.liked;

  Future<void> toggle(ExplorePost post) async {
    final next = !isLiked(post);
    seen[post.id] = post;
    state = {...state, post.id: next};
    if (post.isLocal) return;
    try {
      final api = ref.read(apiClientProvider);
      if (next) {
        await api.putJson('/v1/posts/${post.id}/like');
      } else {
        await api.deleteJson('/v1/posts/${post.id}/like');
      }
      ref.invalidate(likedPostsProvider);
    } catch (_) {
      // Put the heart back if the server did not take it.
      state = {...state, post.id: !next};
    }
  }
}

final postLikesProvider =
    NotifierProvider<PostLikesNotifier, Map<String, bool>>(
      PostLikesNotifier.new,
    );

/// Nearby posts, newest first. Empty when the server has none yet.
final explorePostsProvider = FutureProvider.autoDispose<List<ExplorePost>>((
  ref,
) async {
  await awaitResolvedCoordinates(ref);
  final geo = ref.watch(currentCoordinatesProvider);
  final radius = clientDiscoveryRadius(
    isPremium: ref.watch(isPremiumProvider),
    premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
  );
  try {
    final body = await ref
        .watch(apiClientProvider)
        .getJson(
          '/v1/posts',
          queryParameters: {
            'lat': geo.latitude,
            'lng': geo.longitude,
            'radiusMeters': radius,
          },
        );
    return [
      for (final item in body['data'] as List<dynamic>? ?? const [])
        ExplorePost.fromJson(item as Map<String, dynamic>),
    ];
  } catch (_) {
    // An older server without posts: the feed falls back to products.
    return const [];
  }
});

/// One post by id, for its own page and shared links.
final postByIdProvider = FutureProvider.autoDispose.family<ExplorePost, String>(
  (ref, id) async {
    final body = await ref.watch(apiClientProvider).getJson('/v1/posts/$id');
    return ExplorePost.fromJson(body);
  },
);

/// Debug builds only: a sample photo so a post can be judged with pictures.
String? debugPhoto(String seed, {int size = 800}) =>
    kDebugMode ? 'https://picsum.photos/seed/$seed/$size/$size' : null;

/// Posts the user liked on the server.
final likedPostsProvider = FutureProvider.autoDispose<List<ExplorePost>>((
  ref,
) async {
  try {
    final body = await ref.watch(apiClientProvider).getJson('/v1/posts/liked');
    return [
      for (final item in body['data'] as List<dynamic>? ?? const [])
        ExplorePost.fromJson(item as Map<String, dynamic>),
    ];
  } catch (_) {
    return const [];
  }
});

/// Everything the user has liked: this session's likes first, then the
/// server's, minus anything unliked since.
final savedPostsProvider = Provider.autoDispose<List<ExplorePost>>((ref) {
  final changes = ref.watch(postLikesProvider);
  final seen = ref.read(postLikesProvider.notifier).seen;
  final server = ref.watch(likedPostsProvider).asData?.value ?? const [];
  final posts = <String, ExplorePost>{
    for (final post in seen.values)
      if (changes[post.id] ?? false) post.id: post,
    for (final post in server)
      if (changes[post.id] ?? true) post.id: post,
  };
  return posts.values.toList();
});

/// Bumped when Explore is tapped while already open, so it scrolls to the top.
class ExploreScrollToTopNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void request() => state++;
}

final exploreScrollToTopProvider =
    NotifierProvider<ExploreScrollToTopNotifier, int>(
      ExploreScrollToTopNotifier.new,
    );

/// One shop's posts for its page. Debug builds show sample posts when the
/// shop has none, so the section can be judged.
final shopPostsProvider = FutureProvider.autoDispose
    .family<List<ExplorePost>, ({String id, String name})>((ref, shop) async {
      var posts = <ExplorePost>[];
      try {
        final body = await ref
            .watch(apiClientProvider)
            .getJson('/v1/vendors/${shop.id}/posts');
        posts = [
          for (final item in body['data'] as List<dynamic>? ?? const [])
            ExplorePost.fromJson(item as Map<String, dynamic>),
        ];
      } catch (_) {
        // An older server without posts: nothing to show.
      }
      if (posts.isEmpty && kDebugMode) {
        const captions = [
          'Fresh stock just arrived. Come by this weekend.',
          'Thank you for 100 happy customers!',
          'New festive collection is in the shop.',
        ];
        posts = [
          for (var i = 0; i < captions.length; i++)
            ExplorePost(
              id: 'demo-${shop.id}-$i',
              isLocal: true,
              shop: PostShop(id: shop.id, name: shop.name),
              caption: captions[i],
              images: [
                for (var j = 0; j <= i % 2; j++)
                  'https://picsum.photos/seed/${shop.id}-$i-$j/700/700',
              ],
              createdAt: DateTime.now().subtract(Duration(days: i * 3 + 1)),
            ),
        ];
      }
      return posts;
    });
