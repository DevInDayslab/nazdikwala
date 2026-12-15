import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_chips.dart';
import '../../../core/widgets/app_loader.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../data/listing_models.dart';
import '../data/marketplace_repository.dart';
import 'listing_card.dart';
import 'listing_filter_sheet.dart';

/// The Buy / Sell tab under the Home header. The header's search bar searches it.
class BuySellTab extends ConsumerWidget {
  const BuySellTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final filter = ref.watch(listingFilterProvider);
    final notifier = ref.read(listingFilterProvider.notifier);
    final feed = ref.watch(listingFeedProvider);
    final side = r.homePadding.left;

    return Padding(
      // Room for the Sell button above the bottom bar.
      padding: EdgeInsets.only(top: r.rw(12), bottom: r.rw(120)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Fixed: the categories scroll beside it, never under it.
              Padding(
                padding: EdgeInsets.only(left: side),
                child: _FilterButton(
                  count: filter.sheetCount,
                  onPressed: () async {
                    final next = await showListingFilterSheet(context, filter);
                    if (next != null) notifier.set(next);
                  },
                ),
              ),
              Expanded(
                child: AppChips<String?>(
                  startPadding: r.rw(8),
                  items: [
                    (null, 'All'),
                    for (final category in listingCategories)
                      (category, category),
                  ],
                  selected: filter.category,
                  onSelected: notifier.category,
                ),
              ),
            ],
          ),
          VGapPx(16),
          feed.when(
            skipLoadingOnReload: true,
            loading: () => SizedBox(
              height: r.rw(240),
              child: const Center(child: AppLoader()),
            ),
            error: (_, _) => SizedBox(
              height: r.rw(320),
              child: ProfileEmptyState(
                title: 'Could not load listings',
                subtitle: 'Check your connection and try again.',
                icon: LucideIcons.wifiOff,
                actionLabel: 'Retry',
                onAction: () => ref.invalidate(listingFeedProvider),
              ),
            ),
            data: (listings) => _content(context, ref, filter, listings),
          ),
        ],
      ),
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    ListingFilter filter,
    List<Listing> listings,
  ) {
    final r = context.r;
    if (listings.isEmpty) {
      return SizedBox(
        height: r.rw(320),
        child: ProfileEmptyState(
          title: filter.isDefault ? 'Nothing for sale yet' : 'No matches',
          subtitle: filter.isDefault
              ? 'Be the first to post an ad in your area.'
              : 'Try another category or fewer filters.',
          icon: LucideIcons.tag,
          illustration: 'buy-and-sell',
          actionLabel: filter.isDefault ? null : 'Clear filters',
          onAction: filter.isDefault
              ? null
              : () => ref
                    .read(listingFilterProvider.notifier)
                    .set(const ListingFilter()),
        ),
      );
    }

    if (!filter.isDefault) {
      return _section(
        context,
        '${listings.length} ${listings.length == 1 ? 'result' : 'results'}',
        _ListingGrid(listings),
      );
    }

    final newest = [...listings]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final free = newest.where((listing) => listing.isFree).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (free.isNotEmpty)
          _section(context, 'Free near you', _ListingRow(free)),
        _section(context, 'Just listed', _ListingGrid(newest)),
      ],
    );
  }

  Widget _section(BuildContext context, String title, Widget child) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(bottom: r.rw(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
            child: Text(title, style: AppText.headline(context)),
          ),
          VGapPx(10),
          child,
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(999));
    return Semantics(
      button: true,
      label: count > 0 ? 'Filters, $count applied' : 'Filters',
      onTap: onPressed,
      excludeSemantics: true,
      child: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: AppColors.brandOrange,
        child: Material(
          color: AppColors.tile,
          borderRadius: radius,
          child: InkWell(
            onTap: onPressed,
            borderRadius: radius,
            child: SizedBox(
              // Same height as the category pills beside it.
              height: MediaQuery.textScalerOf(context).scale(r.rw(36)),
              width: r.rw(48),
              child: Icon(
                LucideIcons.slidersHorizontal,
                size: r.sp(18),
                color: AppColors.navy,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ListingRow extends StatelessWidget {
  const _ListingRow(this.listings);

  final List<Listing> listings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    // A Row rather than a fixed-height list: the tallest card sets the height.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, listing) in listings.indexed) ...[
            if (index > 0) HGapPx(10),
            SizedBox(
              width: r.rw(165),
              child: ListingCard(listing: listing),
            ),
          ],
        ],
      ),
    );
  }
}

/// Two columns. Cards share a minimum shape and only grow when text needs it,
/// so large text never clips.
class _ListingGrid extends StatelessWidget {
  const _ListingGrid(this.listings);

  final List<Listing> listings;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return LayoutBuilder(
      builder: (context, box) {
        final side = r.homePadding.left;
        final gap = r.rw(10);
        final columns = box.maxWidth >= 600 ? 3 : 2;
        final width = (box.maxWidth - side * 2 - gap * (columns - 1)) / columns;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final listing in listings)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: width,
                    maxWidth: width,
                    minHeight: width / 0.74,
                  ),
                  child: ListingCard(listing: listing, imageAspectRatio: 8 / 7),
                ),
            ],
          ),
        );
      },
    );
  }
}
