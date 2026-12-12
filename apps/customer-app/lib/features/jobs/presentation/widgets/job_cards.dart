import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../data/jobs_models.dart';

class JobListingCard extends StatelessWidget {
  const JobListingCard({super.key, required this.job, required this.onApply});

  final JobListing job;
  final VoidCallback onApply;

  static String _plain(String text) =>
      text.toLowerCase().replaceAll(RegExp('[^a-z]'), '');

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final whatsApp = job.applyAction == JobApplyAction.whatsApp;
    // The type has its own tag, so keep it (or the "Opening" filler) out of
    // the place line.
    final place = job.subtitle
        .split(' · ')
        .where(
          (part) => part != 'Opening' && _plain(part) != _plain(job.jobType),
        )
        .join(' · ');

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    VGapPx(4),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: r.rw(13),
                          color: AppColors.textSecondary,
                        ),
                        HGapPx(4),
                        Expanded(
                          child: Text(
                            [
                              if (place.isNotEmpty) place,
                              job.distance,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.caption(context),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (job.isSponsored) ...[
                HGapPx(8),
                Text(
                  'Sponsored',
                  key: const Key('job_sponsored_badge'),
                  style: AppText.caption(context, color: AppColors.brandOrange),
                ),
              ],
            ],
          ),
          if (job.jobType.isNotEmpty) ...[
            VGapPx(10),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(10),
                vertical: r.rw(4),
              ),
              decoration: BoxDecoration(
                color: AppColors.tile,
                borderRadius: BorderRadius.circular(r.rw(999)),
              ),
              child: Text(job.jobType, style: AppText.caption(context)),
            ),
          ],
          VGapPx(12),
          const Divider(height: 1, color: AppColors.border),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: Text(job.salaryLabel, style: AppText.price(context)),
              ),
              HGapPx(10),
              FilledButton.icon(
                onPressed: onApply,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  foregroundColor: Colors.white,
                  minimumSize: Size(0, r.rw(40)),
                  padding: EdgeInsets.symmetric(horizontal: r.rw(18)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(r.radiusMd),
                  ),
                  textStyle: AppText.label(context),
                ),
                icon: whatsApp
                    ? Icon(LucideIcons.messageCircle, size: r.rw(15))
                    : null,
                label: Text(whatsApp ? 'WhatsApp' : 'Apply'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
