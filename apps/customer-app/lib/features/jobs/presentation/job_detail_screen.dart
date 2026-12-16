import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../stories/presentation/story_widgets.dart';
import '../application/jobs_provider.dart';
import '../data/jobs_models.dart';
import 'widgets/job_cards.dart';

/// One job: who is hiring, the pay, the full description, and how to apply.
class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final detail = ref.watch(jobDetailProvider(jobId));

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.headerPadding(),
              child: Row(
                children: [
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'Job details',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: detail.when(
                skipLoadingOnReload: true,
                loading: () => const SkeletonListBody(),
                error: (error, _) => Center(
                  child: Padding(
                    padding: r.screenPadding,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error is ApiException && error.statusCode == 404
                              ? 'This job is no longer open.'
                              : 'Could not load this job.',
                          style: AppText.body(context),
                          textAlign: TextAlign.center,
                        ),
                        VGapPx(8),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(jobDetailProvider(jobId)),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (data) => _Body(detail: data),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.detail});

  final JobDetail detail;

  JobListing get job => detail.listing;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final hasDescription = detail.description.isNotEmpty;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: r.screenPadding.copyWith(top: r.rw(4), bottom: r.rw(20)),
            children: [
              _Hero(job: job),
              VGapPx(16),
              _Section(
                title: 'Job details',
                child: _Facts(job: job),
              ),
              VGapPx(16),
              _Section(
                title: 'About this job',
                child: hasDescription
                    ? Text(detail.description, style: AppText.body(context))
                    : Text(
                        'The shop has not added a description yet. Message '
                        'them on WhatsApp to ask about timings, '
                        'requirements and how to join.',
                        style: AppText.body(
                          context,
                          color: AppColors.textSecondary,
                        ),
                      ),
              ),
              if (job.vendorId.isNotEmpty) ...[VGapPx(16), _ShopCard(job: job)],
            ],
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            r.rw(16),
            r.rw(12),
            r.rw(16),
            r.rw(12) + bottom,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: _Actions(detail: detail),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.headline(context)),
          VGapPx(12),
          child,
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.navySoft,
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ShopAvatar(url: job.vendorImageUrl, size: r.rw(40)),
              HGapPx(10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        job.vendorName.isEmpty ? 'Local shop' : job.vendorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.title(context),
                      ),
                    ),
                    if (job.vendorVerified) ...[
                      HGapPx(4),
                      Icon(
                        LucideIcons.badgeCheck,
                        size: r.rw(16),
                        color: AppColors.success,
                      ),
                    ],
                  ],
                ),
              ),
              if (job.isSponsored)
                Text(
                  'Sponsored',
                  style: AppText.caption(context, color: AppColors.brandOrange),
                ),
            ],
          ),
          VGapPx(14),
          Text(job.title, style: AppText.display(context)),
          VGapPx(10),
          Text(
            job.salaryLabel,
            style: AppText.headline(context, color: AppColors.brandOrange),
          ),
        ],
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context) {
    final place = job.subtitle
        .split(' · ')
        .where((part) => part != 'Opening' && part != job.jobType)
        .join(' · ');
    final facts = <(IconData, String, String)>[
      if (job.jobType.isNotEmpty) (LucideIcons.clock, 'Job type', job.jobType),
      (
        LucideIcons.mapPin,
        'Location',
        [if (place.isNotEmpty) place, job.distance].join(' · '),
      ),
      if (job.postedAt != null)
        (LucideIcons.calendar, 'Posted', postedAgo(job.postedAt!)),
    ];
    return Column(
      children: [
        for (var i = 0; i < facts.length; i++) ...[
          if (i > 0) ...[
            VGapPx(12),
            const Divider(height: 1, color: AppColors.border),
            VGapPx(12),
          ],
          _FactRow(icon: facts[i].$1, label: facts[i].$2, value: facts[i].$3),
        ],
      ],
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Row(
      children: [
        Icon(icon, size: r.rw(18), color: AppColors.categoryJobs),
        HGapPx(12),
        Expanded(child: Text(label, style: AppText.caption(context))),
        HGapPx(12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppText.title(context),
          ),
        ),
      ],
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.job});

  final JobListing job;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return InkWell(
      onTap: () => openShopDetail(context, job.vendorId),
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: Container(
        padding: EdgeInsets.all(r.rw(14)),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(r.radiusLg),
        ),
        child: Row(
          children: [
            ShopAvatar(url: job.vendorImageUrl, size: r.rw(44)),
            HGapPx(12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About the shop', style: AppText.caption(context)),
                  Text(
                    job.vendorName.isEmpty ? 'View shop' : job.vendorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(context),
                  ),
                  if ((job.vendorLocality ?? '').isNotEmpty)
                    Text(job.vendorLocality!, style: AppText.caption(context)),
                ],
              ),
            ),
            Icon(
              LucideIcons.chevronRight,
              size: r.rw(18),
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.detail});

  final JobDetail detail;

  JobListing get job => detail.listing;

  Future<void> _open(BuildContext context, Uri uri, String failure) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final whatsapp = (job.whatsappNumber ?? '').replaceAll(RegExp(r'\D'), '');
    final phone = (detail.vendorPhone ?? '').trim();

    final (label, icon, onTap) = whatsapp.isNotEmpty
        ? (
            'Message on WhatsApp',
            LucideIcons.messageCircle,
            () => _open(
              context,
              Uri.parse(
                'https://wa.me/${whatsapp.startsWith('91') ? whatsapp : '91$whatsapp'}'
                '?text=${Uri.encodeComponent('Hi, I am interested in the job: ${job.title}')}',
              ),
              'Could not open WhatsApp',
            ),
          )
        : phone.isNotEmpty
        ? (
            'Call the shop',
            LucideIcons.phone,
            () => _open(
              context,
              Uri(scheme: 'tel', path: phone),
              'Could not start the call',
            ),
          )
        : ('Contact not available', LucideIcons.messageCircle, null);

    return FilledButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: r.rw(18)),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        minimumSize: Size.fromHeight(r.rw(52)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.radiusMd),
        ),
        textStyle: AppText.label(context),
      ),
    );
  }
}
