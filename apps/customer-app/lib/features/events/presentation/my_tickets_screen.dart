import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/events_provider.dart';

class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final tickets = ref.watch(myEventTicketsProvider);

    return ProfileSubScreenScaffold(
      title: 'Event tickets',
      child: tickets.when(
        skipLoadingOnReload: true,
        loading: () => const SkeletonListBody(),
        error: (error, _) => ProfileEmptyState(
          icon: LucideIcons.wifiOff,
          title: 'Could not load your tickets',
          subtitle: 'Check your connection and try again.',
          actionLabel: 'Try again',
          onAction: () => ref.invalidate(myEventTicketsProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return const ProfileEmptyState(
              icon: LucideIcons.ticket,
              title: 'No tickets yet',
              subtitle: 'Tickets you book for local events will appear here.',
            );
          }
          return ListView.separated(
            padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(24)),
            itemCount: items.length,
            separatorBuilder: (_, _) => VGapPx(10),
            itemBuilder: (context, index) {
              final ticket = items[index];
              return ProfileCard(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.push(
                      AppRoutes.ticketDetailPath(ticket.id),
                      extra: ticket,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(r.rw(14)),
                      child: Row(
                        children: [
                          const ProfileIconTile(icon: LucideIcons.ticket),
                          HGapPx(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  ticket.eventTitle ?? 'Event',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.figtree(
                                    fontWeight: FontWeight.w800,
                                    fontSize: r.sp(15),
                                    color: AppColors.navy,
                                  ),
                                ),
                                VGapPx(6),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        ticket.ticketCode,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.figtree(
                                          fontSize: r.sp(12),
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ),
                                    HGapPx(8),
                                    TicketStatusChip(status: ticket.status),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            LucideIcons.chevronRight,
                            size: r.sp(18),
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class TicketStatusChip extends StatelessWidget {
  const TicketStatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final value = status.toLowerCase();
    final color = value.contains('cancel') || value.contains('refund')
        ? AppColors.error
        : value.contains('used') || value.contains('expired')
        ? AppColors.textMuted
        : value.contains('pending') || value.contains('hold')
        ? AppColors.warning
        : AppColors.promoGreen;
    final label = status.isEmpty
        ? status
        : '${status[0].toUpperCase()}${status.substring(1).toLowerCase()}';

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(3)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Text(
        label,
        style: GoogleFonts.figtree(
          fontSize: r.sp(11),
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
