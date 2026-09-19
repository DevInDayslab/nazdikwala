import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import 'post_job_screen.dart';

final vendorPostedJobsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(vendorJobsRepositoryProvider).listJobs();
});

final vendorJobApplicationsProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, jobId) async {
  return ref.watch(vendorJobsRepositoryProvider).listJobApplications(jobId);
});

class VendorPostedJobsScreen extends ConsumerWidget {
  const VendorPostedJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final jobsAsync = ref.watch(vendorPostedJobsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: r.sp(20)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Posted Jobs',
          style: GoogleFonts.inter(
            fontSize: r.sp(18),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(LucideIcons.plus, size: r.sp(20)),
            onPressed: () async {
              final posted = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const PostJobScreen()),
              );
              if (posted == true) {
                ref.invalidate(vendorPostedJobsProvider);
              }
            },
          ),
        ],
      ),
      body: jobsAsync.when(
        skipLoadingOnReload: true,
        loading: () => const SkeletonListBody(),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (jobs) {
          if (jobs.isEmpty) {
            return Center(
              child: Text(
                'No jobs posted yet.',
                style: GoogleFonts.inter(color: AppColors.textMuted),
              ),
            );
          }
          return ListView.separated(
            padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
            itemCount: jobs.length,
            separatorBuilder: (_, _) => VGapPx(12),
            itemBuilder: (context, index) {
              final job = jobs[index];
              return _JobCard(
                job: job,
                onTap: () {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => VendorJobApplicationsScreen(
                        jobId: job['id'] as String,
                        jobTitle: job['title'] as String? ?? 'Job',
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class VendorJobApplicationsScreen extends ConsumerStatefulWidget {
  const VendorJobApplicationsScreen({
    super.key,
    required this.jobId,
    required this.jobTitle,
  });

  final String jobId;
  final String jobTitle;

  @override
  ConsumerState<VendorJobApplicationsScreen> createState() =>
      _VendorJobApplicationsScreenState();
}

class _VendorJobApplicationsScreenState
    extends ConsumerState<VendorJobApplicationsScreen> {
  final Set<String> _updating = {};

  Future<void> _updateStatus(String applicationId, String status) async {
    setState(() => _updating.add(applicationId));
    try {
      await ref.read(vendorJobsRepositoryProvider).updateJobApplicationStatus(
            jobId: widget.jobId,
            applicationId: applicationId,
            status: status,
          );
      ref.invalidate(vendorJobApplicationsProvider(widget.jobId));
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update application')),
      );
    } finally {
      if (mounted) setState(() => _updating.remove(applicationId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final applicationsAsync =
        ref.watch(vendorJobApplicationsProvider(widget.jobId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: r.sp(20)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          widget.jobTitle,
          style: GoogleFonts.inter(
            fontSize: r.sp(18),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: applicationsAsync.when(
        skipLoadingOnReload: true,
        loading: () => const SkeletonListBody(),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (applications) {
          if (applications.isEmpty) {
            return Center(
              child: Text(
                'No applications yet.',
                style: GoogleFonts.inter(color: AppColors.textMuted),
              ),
            );
          }
          return ListView.separated(
            padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
            itemCount: applications.length,
            separatorBuilder: (_, _) => VGapPx(12),
            itemBuilder: (context, index) {
              final application = applications[index];
              final applicationId = application['id'] as String;
              final status =
                  application['status'] as String? ?? 'SUBMITTED';
              final busy = _updating.contains(applicationId);
              final canAct =
                  status == 'SUBMITTED' || status == 'VIEWED';

              return Container(
                margin: r.screenPadding.copyWith(top: 0, bottom: 0),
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
                      application['applicantName'] as String? ?? 'Applicant',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (application['applicantPhone'] != null) ...[
                      VGapPx(4),
                      Text(
                        application['applicantPhone'] as String,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (application['message'] != null) ...[
                      VGapPx(8),
                      Text(
                        application['message'] as String,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    VGapPx(8),
                    Text(
                      status,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                    if (canAct) ...[
                      VGapPx(12),
                      Row(
                        children: [
                          if (status == 'SUBMITTED')
                            Expanded(
                              child: OutlinedButton(
                                onPressed: busy
                                    ? null
                                    : () => _updateStatus(
                                          applicationId,
                                          'VIEWED',
                                        ),
                                child: const Text('Mark viewed'),
                              ),
                            ),
                          if (status == 'SUBMITTED') HGapPx(8),
                          Expanded(
                            child: FilledButton(
                              onPressed: busy
                                  ? null
                                  : () => _updateStatus(
                                        applicationId,
                                        'ACCEPTED',
                                      ),
                              child: const Text('Accept'),
                            ),
                          ),
                          HGapPx(8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: busy
                                  ? null
                                  : () => _updateStatus(
                                        applicationId,
                                        'REJECTED',
                                      ),
                              child: const Text('Reject'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard({required this.job, required this.onTap});

  final Map<String, dynamic> job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: Container(
        margin: r.screenPadding.copyWith(top: 0, bottom: 0),
        padding: EdgeInsets.all(r.rw(14)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job['title'] as String? ?? 'Job',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(15),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  VGapPx(4),
                  Text(
                    job['status'] as String? ?? 'ACTIVE',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(12),
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: r.sp(18),
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
