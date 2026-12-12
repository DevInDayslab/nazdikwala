import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../data/notifications_repository.dart';

class NotificationInboxScreen extends ConsumerWidget {
  const NotificationInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final inbox = ref.watch(notificationInboxProvider);

    return ProfileSubScreenScaffold(
      title: 'Inbox',
      child: inbox.when(
        skipLoadingOnReload: true,
        loading: () => const SkeletonListBody(),
        error: (error, _) => ProfileEmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load your inbox',
          subtitle: 'Check your connection and try again.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(notificationInboxProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const ProfileEmptyState(
              icon: LucideIcons.bellRing,
              title: "You're all caught up",
              subtitle: 'Order updates and account alerts will show up here.',
            );
          }
          return RefreshIndicator(
            color: AppColors.navy,
            onRefresh: () async => ref.invalidate(notificationInboxProvider),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(24)),
              itemCount: items.length,
              separatorBuilder: (_, _) => VGapPx(10),
              itemBuilder: (context, index) {
                final item = items[index];
                return _InboxTile(
                  item: item,
                  onTap: () {
                    ref
                        .read(notificationInboxProvider.notifier)
                        .markRead(item.id);
                    final orderId = item.orderId;
                    if (orderId != null) openOrderDetail(orderId);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({required this.item, required this.onTap});

  final InboxNotification item;
  final VoidCallback onTap;

  IconData get _icon {
    final type = item.type.toLowerCase();
    if (type.contains('order') || type.contains('delivery')) {
      return LucideIcons.package;
    }
    if (type.contains('offer') || type.contains('promo')) {
      return LucideIcons.tag;
    }
    if (type.contains('booking')) return LucideIcons.calendarCheck;
    if (type.contains('message') || type.contains('chat')) {
      return LucideIcons.messageCircle;
    }
    return LucideIcons.bell;
  }

  String? get _timeLabel {
    final created = DateTime.tryParse(item.createdAt ?? '')?.toLocal();
    if (created == null) return null;
    final diff = DateTime.now().difference(created);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${created.day}/${created.month}/${created.year}';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final unread = item.readAt == null;
    final time = _timeLabel;

    return Material(
      color: unread
          ? AppColors.navySoft.withValues(alpha: 0.55)
          : AppColors.surface,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Container(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: unread ? Colors.transparent : AppColors.navySoft,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfileIconTile(
                icon: _icon,
                background: unread ? AppColors.surface : AppColors.navySoft,
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(14),
                              fontWeight: unread
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                        if (time != null) ...[
                          HGapPx(8),
                          Text(
                            time,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(11),
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (item.body.isNotEmpty) ...[
                      VGapPx(4),
                      Text(
                        item.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (unread) ...[
                HGapPx(8),
                Container(
                  margin: EdgeInsets.only(top: r.rh(6)),
                  width: r.rw(8),
                  height: r.rw(8),
                  decoration: const BoxDecoration(
                    color: AppColors.brandOrange,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
