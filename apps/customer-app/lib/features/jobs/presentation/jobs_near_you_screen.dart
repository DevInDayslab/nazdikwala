import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/app_chips.dart';
import '../../../core/widgets/skeleton.dart';
import '../../ads/application/ad_provider.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/jobs_provider.dart';
import '../data/jobs_models.dart';
import 'widgets/job_cards.dart';
import '../../home/presentation/widgets/home_search_bar.dart';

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
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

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
            VGapPx(8),
            HomeSearchBar(
              controller: _search,
              hint: 'Search job title or area',
              sideInset: r.screenPadding.left,
              showMic: false,
              showCamera: false,
              onChanged: (value) => setState(() => _query = value),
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
                      onOpen: () => _open(context, job),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _open(BuildContext context, JobListing job) {
    final adId = job.adId;
    if (adId != null) {
      ref.read(adTrackingProvider).trackClick(adId);
    }
    context.push(AppRoutes.jobPath(job.id));
  }
}

class _TrackedJobCard extends ConsumerStatefulWidget {
  const _TrackedJobCard({super.key, required this.job, required this.onOpen});

  final JobListing job;
  final VoidCallback onOpen;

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
    return JobListingCard(job: widget.job, onOpen: widget.onOpen);
  }
}
