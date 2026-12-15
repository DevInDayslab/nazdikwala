import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../stories/presentation/story_widgets.dart';
import '../../data/jobs_models.dart';

/// "Today", "3 days ago", "2 weeks ago".
String postedAgo(DateTime posted) {
  final days = DateTime.now().difference(posted).inDays;
  if (days < 1) return 'Today';
  if (days == 1) return 'Yesterday';
  if (days < 7) return '$days days ago';
  if (days < 30) return '${days ~/ 7} week${days ~/ 7 == 1 ? '' : 's'} ago';
  return '${days ~/ 30} month${days ~/ 30 == 1 ? '' : 's'} ago';
}

/// A job in the list. The whole card opens the job's page.
class JobListingCard extends StatelessWidget {
  const JobListingCard({super.key, required this.job, required this.onOpen});

  final JobListing job;
  final VoidCallback onOpen;

  static String _plain(String text) =>
      text.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    // The type has its own tag, so keep it (or the "Opening" filler) out of
    // the place line.
    final place = job.subtitle
        .split(' · ')
        .where(
          (part) => part != 'Opening' && _plain(part) != _plain(job.jobType),
        )
        .join(' · ');

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Ink(
            padding: EdgeInsets.all(r.rw(14)),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r.radiusLg),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ShopAvatar(url: job.vendorImageUrl, size: r.rw(44)),
                    HGapPx(12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            job.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title(context),
                          ),
                          if (job.vendorName.isNotEmpty) ...[
                            VGapPx(2),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    job.vendorName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.caption(context),
                                  ),
                                ),
                                if (job.vendorVerified) ...[
                                  HGapPx(4),
                                  Icon(
                                    LucideIcons.badgeCheck,
                                    size: r.rw(13),
                                    color: AppColors.success,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (job.isSponsored) ...[
                      HGapPx(8),
                      Container(
                        key: const Key('job_sponsored_badge'),
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(8),
                          vertical: r.rw(3),
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1E8),
                          borderRadius: BorderRadius.circular(r.rw(999)),
                        ),
                        child: Text(
                          'Sponsored',
                          style: AppText.caption(
                            context,
                            color: AppColors.brandOrange,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                VGapPx(12),
                Wrap(
                  spacing: r.rw(8),
                  runSpacing: r.rw(8),
                  children: [
                    if (job.jobType.isNotEmpty)
                      _Chip(icon: LucideIcons.clock, label: job.jobType),
                    _Chip(
                      icon: LucideIcons.mapPin,
                      label: [
                        if (place.isNotEmpty) place,
                        job.distance,
                      ].join(' · '),
                    ),
                  ],
                ),
                VGapPx(12),
                const Divider(height: 1, color: AppColors.border),
                VGapPx(12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(job.salaryLabel, style: AppText.price(context)),
                          if (job.postedAt != null)
                            Text(
                              postedAgo(job.postedAt!),
                              style: AppText.caption(context),
                            ),
                        ],
                      ),
                    ),
                    HGapPx(10),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: r.rw(16),
                        vertical: r.rw(10),
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.navy,
                        borderRadius: BorderRadius.circular(r.radiusMd),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View job',
                            style: AppText.label(context, color: Colors.white),
                          ),
                          HGapPx(6),
                          Icon(
                            LucideIcons.arrowRight,
                            size: r.rw(14),
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(10), vertical: r.rw(5)),
      decoration: BoxDecoration(
        color: AppColors.tile,
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: r.rw(12), color: AppColors.textSecondary),
          HGapPx(5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption(context),
            ),
          ),
        ],
      ),
    );
  }
}
