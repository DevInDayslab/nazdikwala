import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../data/stories.dart';
import '../../profile/application/profile_provider.dart';
import 'story_viewer_screen.dart';

/// The Explore | Following switch with that view's story strip under it.
class ExploreStoriesHeader extends ConsumerWidget {
  const ExploreStoriesHeader({
    super.key,
    required this.following,
    required this.onChanged,
  });

  final bool following;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final result = ref.watch(storiesProvider(following));
    final loaded = result.hasValue;
    final shops = result.asData?.value ?? const [];
    final savedNone = ref.watch(
      profileProvider.select((profile) => profile.favorites.isEmpty),
    );

    // With nothing to switch between, the pills are only clutter.
    bool hasStories(bool following) =>
        ref.watch(storiesProvider(following)).asData?.value.isNotEmpty ?? false;
    final nearby = hasStories(false);
    final saved = hasStories(true);
    if (!nearby && !saved) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: r.rw(10)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: r.screenPadding.copyWith(top: 0, bottom: 0),
            child: Row(
              children: [
                for (final (value, label) in const [
                  (false, 'Explore'),
                  (true, 'Following'),
                ])
                  Padding(
                    padding: EdgeInsets.only(right: r.rw(8)),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: following == value,
                      showCheckmark: false,
                      selectedColor: AppColors.navy,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.border),
                      shape: const StadiumBorder(),
                      labelStyle: AppText.caption(
                        context,
                        color: following == value
                            ? Colors.white
                            : AppColors.navy,
                      ),
                      onSelected: (_) => onChanged(value),
                    ),
                  ),
              ],
            ),
          ),
          if (following && loaded && shops.isEmpty)
            Container(
              margin: r.screenPadding.copyWith(top: r.rw(10), bottom: r.rw(4)),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.navySoft,
                borderRadius: BorderRadius.circular(r.radiusLg),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.heart,
                    size: 22,
                    color: AppColors.brandOrange,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      savedNone
                          ? 'Tap the heart on a shop to follow it. Its '
                                'stories show up here.'
                          : 'No new stories from your saved shops right now.',
                      style: AppText.caption(context, color: AppColors.navy),
                    ),
                  ),
                ],
              ),
            ),
          if (shops.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: r.screenPadding.copyWith(top: r.rw(8), bottom: r.rw(4)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < shops.length; i++)
                    _StoryRing(shops: shops, index: i),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _StoryRing extends StatelessWidget {
  const _StoryRing({required this.shops, required this.index});

  final List<ShopStories> shops;
  final int index;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final shop = shops[index];
    return Semantics(
      button: true,
      label: 'Stories from ${shop.vendorName}',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(r.radiusMd),
        onTap: () => openStories(context, shops, index),
        child: SizedBox(
          width: r.rw(84),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.brandOrange, width: 2),
                ),
                child: ShopAvatar(url: shop.imageUrl, size: r.rw(58)),
              ),
              VGapPx(4),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                child: Text(
                  shop.vendorName,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption(context, color: AppColors.navy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopAvatar extends StatelessWidget {
  const ShopAvatar({super.key, required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = ColoredBox(
      color: AppColors.navySoft,
      child: Icon(LucideIcons.store, size: size * 0.45, color: AppColors.navy),
    );
    final source = url;
    return ClipOval(
      child: SizedBox.square(
        dimension: size,
        child: source == null
            ? fallback
            : source.startsWith('assets/')
            ? Image.asset(source, fit: BoxFit.cover)
            : Image.network(
                source,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
