import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/events_provider.dart';
import '../data/events_repository.dart';

class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final eventsAsync = ref.watch(localEventsProvider);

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
                  const AppBackButton(),
                  HGapPx(8),
                  Text(
                    'Fun & Events',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: eventsAsync.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(child: Text(error.toString())),
                data: (events) {
                  if (events.isEmpty) {
                    return Center(
                      child: Text(
                        'No local events right now.',
                        style: GoogleFonts.inter(color: AppColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.all(r.rw(16)),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => VGapPx(12),
                    itemBuilder: (context, index) {
                      return _EventCard(event: events[index]);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event});

  final LocalEvent event;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final formatter = _formatEventDate(event.startsAt.toLocal());

    return InkWell(
      onTap: () => context.push(
        AppRoutes.eventDetailPath(event.id),
        extra: event,
      ),
      borderRadius: BorderRadius.circular(r.rw(14)),
      child: Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.title,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                event.statusLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeNavActive,
                ),
              ),
            ],
          ),
          VGapPx(6),
          Text(
            '${event.venueName}${event.city != null ? ' · ${event.city}' : ''}',
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(4),
          Text(
            formatter,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.homeNavActive,
            ),
          ),
          if (event.description != null && event.description!.isNotEmpty) ...[
            VGapPx(8),
            Text(
              event.description!,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
      ),
    );
  }
}

class HGapPx extends SizedBox {
  const HGapPx(double width, {super.key}) : super(width: width);
}

class VGapPx extends SizedBox {
  const VGapPx(double height, {super.key}) : super(height: height);
}

String _formatEventDate(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} · $hour:$minute $suffix';
}
