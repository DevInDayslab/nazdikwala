import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../../core/widgets/app_loader.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../data/listing_models.dart';
import '../data/marketplace_repository.dart';
import 'listing_card.dart';
import 'marketplace_gate.dart';

void refreshListings(WidgetRef ref, [String? id]) {
  ref.invalidate(listingFeedProvider);
  ref.invalidate(myListingsProvider);
  ref.invalidate(listingDetailProvider);
}

/// Marks a live ad sold, or puts any other back up for 30 days.
Future<void> changeListingStatus(
  BuildContext context,
  WidgetRef ref,
  Listing listing,
) async {
  try {
    await ref.read(marketplaceRepositoryProvider).update(listing.id, {
      'action': listing.status == 'active' ? 'sold' : 'relist',
    });
    refreshListings(ref);
  } on Exception catch (error) {
    if (context.mounted) showError(context, error);
  }
}

/// A page with the app's back header over its content.
class MarketplacePage extends StatelessWidget {
  const MarketplacePage({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.headerPadding(bottom: 8),
              child: Row(
                children: [
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(child: Text(title, style: AppText.display(context))),
                ],
              ),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class MyAdsScreen extends ConsumerWidget {
  const MyAdsScreen({super.key});

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Listing listing,
  ) async {
    final confirmed = await showAppConfirmSheet(
      context,
      icon: LucideIcons.trash2,
      title: 'Delete this ad?',
      message: '"${listing.title}" will be taken down.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    try {
      await ref.read(marketplaceRepositoryProvider).delete(listing.id);
      refreshListings(ref);
    } on Exception catch (error) {
      if (context.mounted) showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final ads = ref.watch(myListingsProvider);

    return MarketplacePage(
      title: 'My Ads',
      child: ads.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: AppLoader()),
        error: (_, _) => ProfileEmptyState(
          title: 'Could not load your ads',
          icon: LucideIcons.wifiOff,
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(myListingsProvider),
        ),
        data: (listings) => listings.isEmpty
            ? ProfileEmptyState(
                title: 'No ads yet',
                subtitle: 'Sell something you no longer use.',
                icon: LucideIcons.tag,
                actionLabel: 'Post an ad',
                onAction: () async {
                  if (await ensureMarketplaceTerms(context, ref) &&
                      context.mounted) {
                    await context.push(AppRoutes.postListing);
                  }
                },
              )
            : ListView.separated(
                padding: r.screenPadding.copyWith(
                  bottom: MediaQuery.paddingOf(context).bottom + r.rw(16),
                ),
                itemCount: listings.length,
                separatorBuilder: (_, _) =>
                    const Divider(color: AppColors.border),
                itemBuilder: (context, index) =>
                    _tile(context, ref, listings[index]),
              ),
      ),
    );
  }

  Widget _tile(BuildContext context, WidgetRef ref, Listing listing) {
    final r = context.r;
    final live = listing.status == 'active';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: () => context.push(AppRoutes.listingPath(listing.id)),
      leading: SizedBox.square(
        dimension: r.rw(56),
        child: ListingPhoto(url: listing.images.firstOrNull, radius: r.rw(10)),
      ),
      title: Text(
        listing.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppText.title(context),
      ),
      subtitle: Text(
        '${listing.priceLabel} • '
        '${live ? 'Live' : listing.status.replaceAll('_', ' ')}',
        style: AppText.caption(
          context,
          color: live ? AppColors.success : AppColors.textSecondary,
        ),
      ),
      trailing: PopupMenuButton<String>(
        tooltip: 'Manage ad',
        icon: const Icon(LucideIcons.ellipsisVertical),
        color: AppColors.surface,
        onSelected: (value) => switch (value) {
          'edit' => context.push(AppRoutes.postListing, extra: listing),
          'delete' => _delete(context, ref, listing),
          _ => changeListingStatus(context, ref, listing),
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'edit', child: Text('Edit')),
          if (listing.status != 'under_review')
            PopupMenuItem(
              value: 'status',
              child: Text(live ? 'Mark as Sold' : 'Relist for 30 days'),
            ),
          const PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      ),
    );
  }
}

class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final blocked = ref.watch(blockedUsersProvider);

    return MarketplacePage(
      title: 'Blocked Users',
      child: blocked.when(
        loading: () => const Center(child: AppLoader()),
        error: (_, _) => ProfileEmptyState(
          title: 'Could not load the list',
          icon: LucideIcons.wifiOff,
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(blockedUsersProvider),
        ),
        data: (users) => users.isEmpty
            ? const ProfileEmptyState(
                title: 'No one blocked',
                subtitle: 'People you block in Buy & Sell appear here.',
                icon: LucideIcons.ban,
              )
            : ListView(
                padding: r.screenPadding,
                children: [
                  for (final user in users)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(user.name, style: AppText.title(context)),
                      trailing: TextButton(
                        onPressed: () async {
                          try {
                            await ref
                                .read(marketplaceRepositoryProvider)
                                .unblock(user.userId);
                            ref.invalidate(blockedUsersProvider);
                            ref.invalidate(listingFeedProvider);
                          } on Exception catch (error) {
                            if (context.mounted) showError(context, error);
                          }
                        },
                        child: const Text('Unblock'),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
