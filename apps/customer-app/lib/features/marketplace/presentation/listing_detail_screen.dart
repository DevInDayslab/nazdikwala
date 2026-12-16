import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/share_link.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_loader.dart';
import '../../../core/widgets/primary_button.dart';
import '../../messages/application/messages_provider.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../data/listing_models.dart';
import '../data/marketplace_repository.dart';
import 'listing_card.dart';
import 'listing_gallery.dart';
import 'marketplace_gate.dart';
import 'my_ads_screen.dart';
import 'safety_actions.dart';

class ListingDetailScreen extends ConsumerStatefulWidget {
  const ListingDetailScreen({super.key, required this.idOrCode});

  final String idOrCode;

  @override
  ConsumerState<ListingDetailScreen> createState() =>
      _ListingDetailScreenState();
}

class _ListingDetailScreenState extends ConsumerState<ListingDetailScreen> {
  var _busy = false;

  Future<void> _chat(Listing listing) async {
    setState(() => _busy = true);
    try {
      if (await ensureMarketplaceTerms(context, ref)) {
        final id = await ref
            .read(marketplaceRepositoryProvider)
            .startChat(listing.id);
        await ref.read(messagesProvider.notifier).refresh();
        if (mounted) openChat(context, id);
      }
    } on Exception catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(listingDetailProvider(widget.idOrCode));
    final listing = detail.value;
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        top: listing == null,
        bottom: false,
        child: Column(
          children: [
            if (listing == null)
              Padding(
                padding: r.headerPadding(bottom: 8),
                child: const Row(children: [AppBackButton(), Spacer()]),
              ),
            Expanded(
              child: detail.when(
                loading: () => const Center(child: AppLoader()),
                error: (_, _) => ProfileEmptyState(
                  title: 'This ad is not available',
                  subtitle: 'It may have been sold or removed.',
                  icon: LucideIcons.tag,
                  actionLabel: 'Retry',
                  onAction: () =>
                      ref.invalidate(listingDetailProvider(widget.idOrCode)),
                ),
                data: _body,
              ),
            ),
            if (listing != null) _bottomBar(listing),
          ],
        ),
      ),
    );
  }

  Widget _overflow(Listing listing) => PopupMenuButton<String>(
    tooltip: 'More',
    padding: EdgeInsets.zero,
    color: AppColors.surface,
    onSelected: (value) async {
      if (value == 'report') {
        await reportToModeration(context, ref, listingId: listing.id);
        return;
      }
      final blocked = await blockPerson(
        context,
        ref,
        userId: listing.sellerId,
        name: listing.seller?.name ?? 'this seller',
      );
      if (blocked && mounted) context.pop();
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'report', child: Text('Report ad')),
      PopupMenuItem(value: 'block', child: Text('Block seller')),
    ],
    child: Material(
      color: AppColors.surface,
      shape: const CircleBorder(),
      elevation: 2,
      shadowColor: Colors.black38,
      child: SizedBox.square(
        dimension: context.r.rw(38),
        child: Icon(
          LucideIcons.ellipsisVertical,
          size: context.r.sp(17),
          color: AppColors.navy,
        ),
      ),
    ),
  );

  Widget _body(Listing listing) {
    final r = context.r;
    final seller = listing.seller;

    return ListView(
      padding: EdgeInsets.only(bottom: r.rw(24)),
      children: [
        ListingGallery(
          listing: listing,
          onBack: () => popOrGoHome(context),
          onShare: () => shareLink(
            context,
            message: '${listing.title} • ${listing.priceLabel}',
            link: ShareLinks.listing(listing.shortCode),
            imageUrl: listing.images.firstOrNull,
          ),
          onChat: listing.isMine || listing.status != 'active'
              ? null
              : () => _chat(listing),
          menu: listing.isMine ? null : _overflow(listing),
        ),
        Padding(
          padding: r.screenPadding.copyWith(top: r.rw(16), bottom: 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                listing.priceLabel,
                style: AppText.display(
                  context,
                  color: listing.isFree ? AppColors.success : AppColors.navy,
                ),
              ),
              VGapPx(4),
              Text(listing.title, style: AppText.headline(context)),
              VGapPx(10),
              Wrap(
                spacing: r.rw(8),
                runSpacing: r.rw(6),
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ListingTag(listing.condition),
                  ListingTag(listing.category),
                  if (listing.status != 'active')
                    ListingTag(
                      listing.status.replaceAll('_', ' ').toUpperCase(),
                      color: AppColors.warning,
                      background: AppColors.warningBg,
                    ),
                ],
              ),
              VGapPx(10),
              Text(
                '${listing.placeLabel} • ${listingAge(listing.createdAt)}',
                style: AppText.body(context, color: AppColors.textSecondary),
              ),
              VGapPx(20),
              Text('Description', style: AppText.title(context)),
              VGapPx(6),
              Text(listing.description, style: AppText.body(context)),
              if (seller != null) ...[
                VGapPx(20),
                const Divider(color: AppColors.border),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.navySoft,
                    foregroundColor: AppColors.navy,
                    child: Text(seller.name.characters.first.toUpperCase()),
                  ),
                  title: Text(seller.name, style: AppText.title(context)),
                  subtitle: Text(
                    'Member since ${_month(seller.memberSince)} • '
                    '${seller.activeCount} live, ${seller.soldCount} sold',
                    style: AppText.caption(
                      context,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static String _month(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[date.month - 1]} ${date.year}';
  }

  Widget _bottomBar(Listing listing) {
    final r = context.r;
    final Widget child;
    if (listing.isMine) {
      child = Row(
        children: [
          Expanded(
            child: PrimaryButton(
              label: 'Edit',
              outlined: true,
              onPressed: () =>
                  context.push(AppRoutes.postListing, extra: listing),
            ),
          ),
          HGapPx(12),
          Expanded(
            child: PrimaryButton(
              label: listing.status == 'active' ? 'Mark as Sold' : 'Relist',
              onPressed: listing.status == 'under_review'
                  ? null
                  : () => changeListingStatus(context, ref, listing),
            ),
          ),
        ],
      );
    } else {
      final available = listing.status == 'active';
      child = PrimaryButton(
        label: available ? 'Chat with Seller' : 'No longer available',
        leadingIcon: available ? LucideIcons.messageCircle : null,
        isLoading: _busy,
        onPressed: available && !_busy ? () => _chat(listing) : null,
      );
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            r.homePadding.left,
            r.rw(10),
            r.homePadding.left,
            r.rw(10),
          ),
          child: child,
        ),
      ),
    );
  }
}
