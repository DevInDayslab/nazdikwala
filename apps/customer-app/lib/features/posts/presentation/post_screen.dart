import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../profile/application/profile_provider.dart';
import '../../search/presentation/widgets/explore_post_feed.dart';
import '../data/explore_post.dart';
import 'follow_shop.dart';
import 'shop_posts_section.dart';

/// One post on its own page, where a shared link lands.
class PostScreen extends ConsumerWidget {
  const PostScreen({super.key, required this.postId, this.initial});

  final String postId;

  /// The post when the caller already has it (sample or product-based
  /// posts the server does not know).
  final ExplorePost? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final post = initial != null
        ? AsyncData(initial!)
        : ref.watch(postByIdProvider(postId));
    final favorites = ref.watch(profileProvider).favorites;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      appBar: AppBar(
        backgroundColor: AppColors.homeBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: AppColors.navy),
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Text(
          'Post',
          style: GoogleFonts.figtree(
            fontWeight: FontWeight.w800,
            color: AppColors.navy,
          ),
        ),
      ),
      body: post.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.navy),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: EdgeInsets.all(r.rw(32)),
            child: Text(
              'This post is not available any more.',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        data: (item) => SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            vertical: r.rh(8),
            horizontal: r.rw(12),
          ),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                child: PostCard(
                  post: item,
                  fullCaption: true,
                  following: favorites.any((f) => f.vendorId == item.shop.id),
                  onOpenShop: () => openPostShop(context, item.shop),
                  onFollow: () => toggleFollowShop(context, ref, item.shop),
                ),
              ),
              ShopPostsSection(
                shopId: item.shop.id,
                shopName: item.shop.name,
                excludePostId: item.id,
                title: 'More from this shop',
                subtitle: 'Other posts',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
