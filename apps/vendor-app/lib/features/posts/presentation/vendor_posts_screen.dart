import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/resolved_shop_image.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../core/widgets/vendor_error_state.dart';
import '../../stories/presentation/story_chrome.dart';
import '../data/vendor_posts_repository.dart';
import 'post_composer_screen.dart';

/// The shop's posts, with add and delete. Posts show on customers' Explore.
class VendorPostsScreen extends ConsumerWidget {
  const VendorPostsScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final posted = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const PostComposerScreen()));
    if (posted == true) ref.invalidate(vendorPostsProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this post?'),
        content: const Text('Customers will no longer see it.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(vendorPostsRepositoryProvider).delete(id);
      ref.invalidate(vendorPostsProvider);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final posts = ref.watch(vendorPostsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StoryPageHeader('Posts'),
            Expanded(
              child: posts.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => VendorErrorState(
                  title: 'Could not load posts',
                  error: error,
                  onRetry: () => ref.invalidate(vendorPostsProvider),
                ),
                data: (items) => items.isEmpty
                    ? const _NoPosts()
                    : ListView.separated(
                        padding: r.screenInsets(top: r.rh(4), bottom: r.rh(16)),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => VGapPx(12),
                        itemBuilder: (context, index) => _PostTile(
                          post: items[index],
                          onDelete: () => _delete(
                            context,
                            ref,
                            items[index]['id'] as String,
                          ),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
              child: FilledButton.icon(
                style: storyPrimaryButtonStyle(context),
                onPressed: () => _add(context, ref),
                icon: const Icon(LucideIcons.plus, size: 20),
                label: const Text('New post'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PostTile extends StatelessWidget {
  const _PostTile({required this.post, required this.onDelete});

  final Map<String, dynamic> post;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final images = (post['imageUrls'] as List<dynamic>? ?? []).cast<String>();
    final caption = post['caption'] as String? ?? '';
    final likes = post['likeCount'] as int? ?? 0;

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(r.rw(10)),
            child: SizedBox.square(
              dimension: r.rw(56),
              child: images.isEmpty
                  ? const ColoredBox(color: AppColors.border)
                  : ResolvedShopImage(source: images.first, fit: BoxFit.cover),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  caption.isEmpty ? 'Photo post' : caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  '${images.length} photo${images.length == 1 ? '' : 's'}  •  $likes like${likes == 1 ? '' : 's'}',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete post',
            icon: Icon(
              LucideIcons.trash2,
              size: r.sp(20),
              color: AppColors.textSecondary,
            ),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _NoPosts extends StatelessWidget {
  const _NoPosts();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Center(
      child: Padding(
        padding: EdgeInsets.all(r.rw(32)),
        child: Text(
          'No posts yet. Share photos of your shop or products with a caption and nearby customers will see them on Explore.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            height: 1.4,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
