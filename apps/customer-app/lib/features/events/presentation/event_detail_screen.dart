import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../application/events_provider.dart';
import '../data/events_repository.dart';

class EventDetailScreen extends ConsumerWidget {
  const EventDetailScreen({super.key, required this.eventId, this.initial});

  final String eventId;
  final LocalEvent? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final detailAsync = ref.watch(localEventDetailProvider(eventId));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(8), r.rh(8), r.rw(16), 0),
              child: Row(
                children: [
                  AppBackButton(onPressed: () => context.pop()),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      'Event',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(18),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: detailAsync.when(
                loading: () => initial == null
                    ? const Center(child: CircularProgressIndicator())
                    : _EventDetailBody(event: initial!),
                error: (error, _) => initial != null
                    ? _EventDetailBody(event: initial!)
                    : Center(child: Text(error.toString())),
                data: (event) => _EventDetailBody(event: event),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventDetailBody extends StatelessWidget {
  const _EventDetailBody({required this.event});

  final LocalEvent event;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return ListView(
      padding: EdgeInsets.all(r.rw(16)),
      children: [
        Text(
          event.title,
          style: GoogleFonts.inter(
            fontSize: r.sp(22),
            fontWeight: FontWeight.w800,
          ),
        ),
        VGapPx(8),
        Text(
          event.statusLabel,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w700,
            color: AppColors.homeNavActive,
          ),
        ),
        VGapPx(8),
        Text(
          event.venueName,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            color: AppColors.textSecondary,
          ),
        ),
        if (event.address != null && event.address!.isNotEmpty) ...[
          VGapPx(4),
          Text(
            event.address!,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              color: AppColors.textMuted,
            ),
          ),
        ],
        VGapPx(8),
        Text(
          event.startsAt.toLocal().toString(),
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
          ),
        ),
        if (event.description != null && event.description!.isNotEmpty) ...[
          VGapPx(16),
          Text(
            event.description!,
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}
