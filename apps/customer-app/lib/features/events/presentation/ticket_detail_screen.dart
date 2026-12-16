import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/skeleton.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/events_provider.dart';
import 'my_tickets_screen.dart';
import '../data/events_repository.dart';

class TicketDetailScreen extends ConsumerWidget {
  const TicketDetailScreen({super.key, required this.ticketId, this.initial});

  final String ticketId;
  final EventTicket? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(myEventTicketDetailProvider(ticketId));

    return ProfileSubScreenScaffold(
      title: 'Ticket',
      child: detail.when(
        skipLoadingOnReload: true,
        loading: () => initial == null
            ? const SkeletonListBody()
            : _TicketQrBody(ticket: initial!),
        error: (error, _) => initial != null
            ? _TicketQrBody(ticket: initial!)
            : ProfileEmptyState(
                icon: LucideIcons.wifiOff,
                title: 'Could not load this ticket',
                subtitle: 'Check your connection and try again.',
                actionLabel: 'Try again',
                onAction: () =>
                    ref.invalidate(myEventTicketDetailProvider(ticketId)),
              ),
        data: (ticket) => _TicketQrBody(ticket: ticket),
      ),
    );
  }
}

class _TicketQrBody extends StatelessWidget {
  const _TicketQrBody({required this.ticket});

  final EventTicket ticket;

  void _openEvent(BuildContext context) =>
      context.push(AppRoutes.eventPagePath(ticket.eventId));

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final payload = ticket.qrPayload ?? ticket.ticketCode;
    return ListView(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(32)),
      children: [
        ProfileCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: AppColors.navy,
                child: InkWell(
                  key: const Key('ticket_open_event'),
                  onTap: () => _openEvent(context),
                  child: Padding(
                    padding: EdgeInsets.all(r.rw(18)),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.ticket,
                          size: r.sp(24),
                          color: AppColors.brandOrange,
                        ),
                        HGapPx(12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ticket.eventTitle ?? 'Event',
                                style: AppText.headline(
                                  context,
                                  color: Colors.white,
                                ),
                              ),
                              VGapPx(2),
                              Text(
                                ticket.venueName == null
                                    ? 'View event'
                                    : '${ticket.venueName} · View event',
                                style: AppText.caption(
                                  context,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                        HGapPx(8),
                        Icon(
                          LucideIcons.chevronRight,
                          size: r.sp(20),
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(18),
                  r.rh(16),
                  r.rw(18),
                  r.rh(4),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ticket code',
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(12),
                              color: AppColors.textMuted,
                            ),
                          ),
                          VGapPx(2),
                          Text(
                            ticket.ticketCode,
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(15),
                              fontWeight: FontWeight.w800,
                              color: AppColors.navy,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TicketStatusChip(status: ticket.status),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                child: const _DashedDivider(),
              ),
              Center(
                child: Container(
                  padding: EdgeInsets.all(r.rw(10)),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(r.radiusLg),
                    border: Border.all(color: AppColors.navySoft),
                  ),
                  child: QrImageView(
                    key: const Key('ticket_qr_image'),
                    data: payload,
                    size: r.rw(210),
                    eyeStyle: const QrEyeStyle(
                      eyeShape: QrEyeShape.square,
                      color: AppColors.navy,
                    ),
                    dataModuleStyle: const QrDataModuleStyle(
                      dataModuleShape: QrDataModuleShape.square,
                      color: AppColors.navy,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(24),
                  r.rh(14),
                  r.rw(24),
                  r.rh(20),
                ),
                child: Text(
                  'Show this QR at the gate. Each person needs their own ticket.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashedDivider extends StatelessWidget {
  const _DashedDivider();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dash = 6.0;
        const gap = 5.0;
        final count = (constraints.maxWidth / (dash + gap)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(width: dash, height: 1.5, color: AppColors.border),
          ),
        );
      },
    );
  }
}
