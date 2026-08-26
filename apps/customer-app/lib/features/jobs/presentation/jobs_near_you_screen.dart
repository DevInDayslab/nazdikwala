import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../application/jobs_provider.dart';
import '../data/jobs_models.dart';
import '../data/jobs_repository.dart';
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
              padding: r.headerPadding(),
              child: Row(
                children: [
                  AppBackButton(onPressed: () => context.pop()),
                  SizedBox(width: r.headerBackGap),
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
    if (!AppConfig.useApi) {
      final message = job.applyAction == JobApplyAction.applyNow
          ? 'Application submitted for ${job.title}'
          : 'Opening WhatsApp for ${job.title}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    if (job.applyAction == JobApplyAction.whatsApp) {
      _openWhatsApp(context, job);
      return;
    }

    ref.read(jobsRepositoryProvider).applyToJob(job.id).then((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application submitted for ${job.title}')),
      );
    }).catchError((_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not apply. Sign in and try again.'),
        ),
      );
    });
  }

  Future<void> _openWhatsApp(BuildContext context, JobListing job) async {
    final raw = job.whatsappNumber;
    if (raw == null || raw.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('WhatsApp contact not available')),
      );
      return;
    }

    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final phone = digits.startsWith('91') ? digits : '91$digits';
    final message = Uri.encodeComponent(
      'Hi, I am interested in the job: ${job.title}',
    );
    final uri = Uri.parse('https://wa.me/$phone?text=$message');
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!context.mounted) return;
    if (!launched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open WhatsApp')),
      );
    }
  }
}
