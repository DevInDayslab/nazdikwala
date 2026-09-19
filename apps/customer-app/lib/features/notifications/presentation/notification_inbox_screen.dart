import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/notifications_repository.dart';

class NotificationInboxScreen extends ConsumerWidget {
  const NotificationInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final inbox = ref.watch(notificationInboxProvider);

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
                  AppBackButton(),
                  HGapPx(8),
                  Text(
                    'Inbox',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(18),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: inbox.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(child: Text('$error')),
                data: (items) {
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        'No notifications yet',
                        style: GoogleFonts.inter(color: AppColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(12), r.rw(16), r.rh(24)),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => VGapPx(10),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return InkWell(
                        onTap: () => ref
                            .read(notificationInboxProvider.notifier)
                            .markRead(item.id),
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
                                item.title,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              VGapPx(4),
                              Text(
                                item.body,
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(13),
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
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
