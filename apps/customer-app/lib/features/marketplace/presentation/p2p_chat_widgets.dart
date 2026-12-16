import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../messages/application/messages_provider.dart';
import '../../messages/data/messages_models.dart';
import '../data/listing_models.dart';
import '../data/marketplace_repository.dart';
import 'listing_card.dart';
import 'marketplace_gate.dart';
import 'safety_actions.dart';

/// Thumbnail, title, price and status of one item, tappable while it is live.
class _ListingLine extends StatelessWidget {
  const _ListingLine(this.listing);

  final ListingSummary listing;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final badge = listing.badge;
    return InkWell(
      onTap: listing.status == 'removed' && !listing.isMine
          ? null
          : () => context.push(AppRoutes.listingPath(listing.id)),
      child: Padding(
        padding: EdgeInsets.all(r.rw(10)),
        child: Row(
          children: [
            SizedBox.square(
              dimension: r.rw(48),
              child: ListingPhoto(url: listing.imageUrl, radius: r.rw(8)),
            ),
            HGapPx(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    listing.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(context),
                  ),
                  Text(
                    listing.priceLabel,
                    style: AppText.label(context, color: AppColors.navy),
                  ),
                ],
              ),
            ),
            if (badge != null)
              ListingTag(
                badge,
                color: AppColors.warning,
                background: AppColors.warningBg,
              ),
          ],
        ),
      ),
    );
  }
}

/// Pinned over a Buy & Sell thread: the item in question and a safety note.
class P2pChatBanner extends StatelessWidget {
  const P2pChatBanner({super.key, this.listing});

  final ListingSummary? listing;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (listing case final listing?) _ListingLine(listing),
        const _Disclaimer(),
      ],
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final style = AppText.caption(context, color: AppColors.textSecondary);
    return Container(
      margin: EdgeInsets.fromLTRB(r.rw(12), r.rw(4), r.rw(12), r.rw(4)),
      padding: EdgeInsets.all(r.rw(10)),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.info, size: r.sp(16), color: AppColors.warning),
          HGapPx(8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Disclaimer: ',
                    style: style.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(
                    text:
                        'Gloxal only connects buyers and sellers and does '
                        'not verify listings or handle payments. Deal '
                        'directly at your own discretion.',
                  ),
                ],
              ),
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// The card posted into the thread when a buyer asks about an item.
class ListingInquiryCard extends StatelessWidget {
  const ListingInquiryCard({
    super.key,
    required this.listing,
    required this.isMine,
  });

  final ListingSummary listing;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: SizedBox(
        width: r.rw(260),
        child: Material(
          color: AppColors.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusLg),
            side: const BorderSide(color: AppColors.border),
          ),
          child: _ListingLine(listing),
        ),
      ),
    );
  }
}

/// Report and block, one tap from the chat header.
Future<void> showP2pSafetySheet(
  BuildContext context,
  WidgetRef ref,
  Conversation conversation,
) async {
  final peerId = conversation.peerUserId;
  if (peerId == null) return;
  final action = await showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(LucideIcons.flag),
            title: const Text('Report'),
            onTap: () => Navigator.of(context).pop('report'),
          ),
          ListTile(
            leading: const Icon(LucideIcons.ban, color: AppColors.error),
            title: Text(conversation.blockedByMe ? 'Unblock' : 'Block'),
            onTap: () => Navigator.of(context).pop('block'),
          ),
        ],
      ),
    ),
  );
  if (action == null || !context.mounted) return;
  if (action == 'report') {
    await reportToModeration(context, ref, conversationId: conversation.id);
    return;
  }
  if (conversation.blockedByMe) {
    try {
      await ref.read(marketplaceRepositoryProvider).unblock(peerId);
    } on Exception catch (error) {
      if (context.mounted) showError(context, error);
      return;
    }
  } else if (!await blockPerson(
    context,
    ref,
    userId: peerId,
    name: conversation.title,
  )) {
    return;
  }
  await ref.read(messagesProvider.notifier).refresh();
}
