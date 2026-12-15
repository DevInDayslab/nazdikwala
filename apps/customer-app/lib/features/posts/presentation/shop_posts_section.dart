import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/widgets/home_section_header.dart';
import '../data/explore_post.dart';
import 'post_gallery_screen.dart';

/// A shop's latest posts as a swipeable row, on the shop's page. Hidden
/// when the shop has not posted.
class ShopPostsSection extends ConsumerWidget {
  const ShopPostsSection({
    super.key,
    required this.shopId,
    required this.shopName,
  });

  final String shopId;
  final String shopName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final posts = ref
        .watch(shopPostsProvider((id: shopId, name: shopName)))
        .asData
        ?.value;
    if (posts == null || posts.isEmpty) return const SizedBox.shrink();
    final r = context.r;
    final width = r.rw(210);

    return Padding(
      padding: EdgeInsets.only(top: r.rh(18), bottom: r.rh(4)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HomeSectionHeader(
            icon: LucideIcons.images,
            title: 'Posts',
            subtitle: 'Latest from this shop',
          ),
          SizedBox(height: r.rh(12)),
          SizedBox(
            height: width + r.rh(74),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
              itemCount: posts.length,
              separatorBuilder: (_, _) => SizedBox(width: r.rw(12)),
              itemBuilder: (context, index) =>
                  _PostTile(post: posts[index], width: width),
            ),
          ),
        ],
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post, required this.width});

  final ExplorePost post;
  final double width;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final caption = post.caption.trim();
    final image = post.images.isEmpty ? null : post.images.first;

    return GestureDetector(
      // Sample posts have no page of their own, so they open their photos.
      onTap: post.isLocal
          ? (post.images.isEmpty
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      fullscreenDialog: true,
                      builder: (_) => PostGalleryScreen(images: post.images),
                    ),
                  ))
          : () => context.push('/posts/${post.id}'),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(r.rw(16)),
              child: SizedBox.square(
                dimension: width,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: AppColors.navySoft,
                      child: image == null
                          ? const Icon(
                              LucideIcons.image,
                              color: AppColors.textSecondary,
                            )
                          : Image.network(
                              image,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                LucideIcons.image,
                                color: AppColors.textSecondary,
                              ),
                            ),
                    ),
                    if (post.images.length > 1)
                      Positioned(
                        top: r.rw(8),
                        right: r.rw(8),
                        child: Container(
                          padding: EdgeInsets.all(r.rw(5)),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            LucideIcons.layers,
                            size: r.sp(13),
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            SizedBox(height: r.rh(8)),
            if (post.age != null)
              Text(
                post.age!,
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            if (caption.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: r.rh(2)),
                child: Text(
                  caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    height: 1.3,
                    fontWeight: FontWeight.w500,
                    color: AppColors.navy,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
