import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../ads/application/ad_provider.dart';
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
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'Jobs Near You',
                      style: GoogleFonts.figtree(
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
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(child: Text(error.toString())),
                data: (jobs) {
                  if (jobs.isEmpty) {
                    return Center(
                      child: Text(
                        'No jobs found nearby yet.',
                        style: GoogleFonts.figtree(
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
                      return _TrackedJobCard(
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
    final adId = job.adId;
    if (adId != null) {
      ref.read(adTrackingProvider).trackClick(adId);
    }
    if (!AppConfig.useApi) {
      final message = job.applyAction == JobApplyAction.applyNow
          ? 'Application submitted for ${job.title}'
          : 'Opening WhatsApp for ${job.title}';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
      return;
    }

    if (job.applyAction == JobApplyAction.whatsApp) {
      _openWhatsApp(context, job);
      return;
    }

    ref
        .read(jobsRepositoryProvider)
        .applyToJob(job.id)
        .then((_) {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Application submitted for ${job.title}')),
          );
        })
        .catchError((_) {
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open WhatsApp')));
    }
  }
}

class _TrackedJobCard extends ConsumerStatefulWidget {
  const _TrackedJobCard({required this.job, required this.onApply});

  final JobListing job;
  final VoidCallback onApply;

  @override
  ConsumerState<_TrackedJobCard> createState() => _TrackedJobCardState();
}

class _TrackedJobCardState extends ConsumerState<_TrackedJobCard> {
  @override
  void initState() {
    super.initState();
    final adId = widget.job.adId;
    if (adId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(adTrackingProvider).trackImpression(adId);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return JobListingCard(job: widget.job, onApply: widget.onApply);
  }
}
