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

class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final tickets = ref.watch(myEventTicketsProvider);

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
                    'Event tickets',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: tickets.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(child: Text('$error')),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        'No tickets yet',
                        style: GoogleFonts.inter(color: AppColors.textMuted),
                      ),
                    );
                  }
                      return ListView.separated(
                    padding: EdgeInsets.all(r.rw(16)),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => VGapPx(10),
                    itemBuilder: (context, index) {
                      final ticket = items[index];
                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => context.push(
                            AppRoutes.ticketDetailPath(ticket.id),
                            extra: ticket,
                          ),
                          borderRadius: BorderRadius.circular(r.radiusLg),
                          child: Container(
                        padding: EdgeInsets.all(r.rw(14)),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(r.radiusLg),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ticket.eventTitle ?? 'Event',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w800,
                                fontSize: r.sp(15),
                              ),
                            ),
                            VGapPx(4),
                            Text(
                              '${ticket.ticketCode} · ${ticket.status}',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(13),
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                        ),
                      );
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
