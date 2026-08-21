import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/jobs_provider.dart';
import '../data/jobs_models.dart';
import 'widgets/job_cards.dart';

class JobsNearYouScreen extends ConsumerStatefulWidget {
  const JobsNearYouScreen({super.key});

  @override
  ConsumerState<JobsNearYouScreen> createState() => _JobsNearYouScreenState();
}

class _JobsNearYouScreenState extends ConsumerState<JobsNearYouScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final jobsAsync = ref.watch(jobsListProvider);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(4),
                r.rh(8),
                r.screenPadding.right,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size(r.rw(40), r.rw(40)),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      'Jobs Near You',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            Expanded(
              child: jobsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(child: Text(error.toString())),
                data: (jobs) {
                  if (jobs.isEmpty) {
                    return Center(
                      child: Text(
                        'No jobs found nearby yet.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          color: AppColors.textMuted,
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: r.rh(24)),
                    itemCount: jobs.length,
                    separatorBuilder: (_, _) => VGapPx(12),
                    itemBuilder: (context, index) {
                      final job = jobs[index];
                      return JobListingCard(
                        job: job,
                        onApply: () => _onApply(context, job),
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

  void _onApply(BuildContext context, JobListing job) {
    final message = job.applyAction == JobApplyAction.applyNow
        ? 'Application submitted for ${job.title}'
        : 'Opening WhatsApp for ${job.title}';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
