import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_chips.dart';
import '../../../core/widgets/app_search_bar.dart';
import '../../../core/widgets/skeleton.dart';
import '../../ads/application/ad_provider.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/jobs_provider.dart';
import '../data/jobs_models.dart';
import '../data/jobs_repository.dart';
import 'widgets/job_cards.dart';

enum _JobSort {
  nearest('Nearest first'),
  pay('Highest pay');

  const _JobSort(this.label);
  final String label;
}

class JobsNearYouScreen extends ConsumerStatefulWidget {
  const JobsNearYouScreen({super.key});

  @override
  ConsumerState<JobsNearYouScreen> createState() => _JobsNearYouScreenState();
}

class _JobsNearYouScreenState extends ConsumerState<JobsNearYouScreen> {
  String _query = '';
  String _type = '';
  _JobSort _sort = _JobSort.nearest;

  List<JobListing> _visible(List<JobListing> jobs) {
    final query = _query.trim().toLowerCase();
    return [
      for (final job in jobs)
        if ((_type.isEmpty || job.jobType == _type) &&
            (query.isEmpty ||
                '${job.title} ${job.subtitle}'.toLowerCase().contains(query)))
          job,
    ]..sort(
      (a, b) => switch (_sort) {
        _JobSort.nearest => (a.distanceKm ?? 1e9).compareTo(
          b.distanceKm ?? 1e9,
        ),
        _JobSort.pay => b.salaryMinor.compareTo(a.salaryMinor),
      },
    );
  }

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
            Padding(
              padding: r.screenPadding.copyWith(top: r.rw(8), bottom: 0),
              child: AppSearchBar(
                hintText: 'Search job title or area',
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            VGapPx(12),
            // Chips come from the job types actually on offer.
            AppChips<String>(
              items: [
                ('', 'All jobs'),
                for (final type in {
                  for (final job in jobsAsync.asData?.value ?? <JobListing>[])
                    if (job.jobType.isNotEmpty) job.jobType,
                })
                  (type, type),
              ],
              selected: _type,
              onSelected: (value) => setState(() => _type = value),
            ),
            Expanded(
              child: jobsAsync.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (_, _) => Center(
                  child: TextButton(
                    onPressed: () => ref.invalidate(jobsListProvider),
                    child: const Text('Could not load jobs. Retry'),
                  ),
                ),
                data: (jobs) => _list(context, _visible(jobs)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<JobListing> jobs) {
    final r = context.r;

    return Column(
      children: [
        Padding(
          padding: r.screenPadding.copyWith(top: r.rw(4), bottom: r.rw(4)),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${jobs.length} job${jobs.length == 1 ? '' : 's'}',
                  style: AppText.label(context),
                ),
              ),
              PopupMenuButton<_JobSort>(
                initialValue: _sort,
                color: AppColors.surface,
                onSelected: (value) => setState(() => _sort = value),
                itemBuilder: (context) => [
                  for (final sort in _JobSort.values)
                    PopupMenuItem(value: sort, child: Text(sort.label)),
                ],
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: r.rw(10)),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.arrowUpDown,
                        size: r.rw(14),
                        color: AppColors.navy,
                      ),
                      HGapPx(6),
                      Text(
                        _sort.label,
                        style: AppText.label(context, color: AppColors.navy),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: jobs.isEmpty
              ? const ProfileEmptyState(
                  title: 'No jobs found',
                  subtitle: 'Try a different search or filter.',
                  icon: LucideIcons.briefcase,
                )
              : ListView.separated(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.only(
                    bottom: MediaQuery.paddingOf(context).bottom + r.rw(16),
                  ),
                  itemCount: jobs.length,
                  separatorBuilder: (_, _) => VGapPx(10),
                  itemBuilder: (context, index) {
                    final job = jobs[index];
                    return _TrackedJobCard(
                      key: ValueKey(job.id),
                      job: job,
                      onApply: () => _onApply(context, job),
                    );
                  },
                ),
        ),
      ],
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
  const _TrackedJobCard({super.key, required this.job, required this.onApply});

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
