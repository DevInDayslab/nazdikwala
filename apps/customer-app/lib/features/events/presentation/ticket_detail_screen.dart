import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/events_provider.dart';
import '../data/events_repository.dart';

class TicketDetailScreen extends ConsumerWidget {
  const TicketDetailScreen({super.key, required this.ticketId, this.initial});

  final String ticketId;
  final EventTicket? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final detail = ref.watch(myEventTicketDetailProvider(ticketId));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(16), 0),
              child: Row(
                children: [
                  AppBackButton(),
                  HGapPx(8),
                  Text(
                    'Ticket',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: detail.when(
                skipLoadingOnReload: true,
                loading: () => initial == null
                    ? const SkeletonListBody()
                    : _TicketQrBody(ticket: initial!),
                error: (error, _) => initial != null
                    ? _TicketQrBody(ticket: initial!)
                    : Center(child: Text('$error')),
                data: (ticket) => _TicketQrBody(ticket: ticket),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TicketQrBody extends StatelessWidget {
  const _TicketQrBody({required this.ticket});

  final EventTicket ticket;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final payload = ticket.qrPayload ?? ticket.ticketCode;
    return ListView(
      padding: EdgeInsets.all(r.rw(16)),
      children: [
        Text(
          ticket.eventTitle ?? 'Event',
          style: GoogleFonts.inter(
            fontSize: r.sp(20),
            fontWeight: FontWeight.w800,
          ),
        ),
        VGapPx(8),
        Text(
          '${ticket.status} · ${ticket.ticketCode}',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            color: AppColors.textSecondary,
          ),
        ),
        VGapPx(24),
        Center(
          child: QrImageView(
            key: const Key('ticket_qr_image'),
            data: payload,
            size: r.rw(220),
          ),
        ),
        VGapPx(12),
        Text(
          'Show this QR at the gate. Each person needs their own ticket.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
