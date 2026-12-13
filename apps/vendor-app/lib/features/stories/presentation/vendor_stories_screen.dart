import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/widgets/vendor_error_state.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/resolved_shop_image.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/vendor_stories_repository.dart';
import 'story_chrome.dart';
import 'story_composer_screen.dart';

/// The shop's live stories, with add and delete.
class VendorStoriesScreen extends ConsumerWidget {
  const VendorStoriesScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final posted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const StoryComposerScreen()),
    );
    if (posted == true) ref.invalidate(vendorStoriesProvider);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this story?'),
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
      await ref.read(vendorStoriesRepositoryProvider).delete(id);
      ref.invalidate(vendorStoriesProvider);
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final stories = ref.watch(vendorStoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StoryPageHeader('Stories'),
            Expanded(
              child: stories.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => VendorErrorState(
                  title: 'Could not load stories',
                  error: error,
                  onRetry: () => ref.invalidate(vendorStoriesProvider),
                ),
                data: (items) => items.isEmpty
                    ? const _NoStories()
                    : ListView.separated(
                        padding: r.screenInsets(top: r.rh(4), bottom: r.rh(16)),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => VGapPx(12),
                        itemBuilder: (context, index) => _StoryTile(
                          story: items[index],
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
                label: const Text('New story'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoryTile extends StatelessWidget {
  const _StoryTile({required this.story, required this.onDelete});

  final Map<String, dynamic> story;
  final VoidCallback onDelete;

  String get _expiry {
    final expires = DateTime.tryParse(story['expiresAt'] as String? ?? '');
    final hours = expires == null
        ? 0
        : expires.difference(DateTime.now()).inHours;
    return hours < 1 ? 'Expires within an hour' : 'Expires in $hours h';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isImage = story['type'] == 'image';
    final text = story['text'] as String? ?? '';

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
              dimension: r.rw(52),
              child: isImage
                  ? ResolvedShopImage(
                      source: story['imageUrl'] as String? ?? '',
                      fit: BoxFit.cover,
                    )
                  : ColoredBox(
                      color: storyColorFrom(story['bgColor'] as String?),
                      child: const Icon(LucideIcons.type, color: Colors.white),
                    ),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  text.isEmpty ? 'Photo' : text,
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
                  _expiry,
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
            tooltip: 'Delete story',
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

class _NoStories extends StatelessWidget {
  const _NoStories();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Center(
      child: SingleChildScrollView(
        padding: r.screenInsets(top: 0, bottom: 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/empty/not_found.png',
              height: r.rw(170),
              excludeFromSemantics: true,
            ),
            VGapPx(16),
            Text(
              'No live stories',
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Anything you post shows for 24 hours.',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
