import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/jobs_models.dart';

class JobListingCard extends StatelessWidget {
  const JobListingCard({
    super.key,
    required this.job,
    required this.onApply,
  });

  final JobListing job;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: r.rw(44),
                height: r.rw(44),
                decoration: BoxDecoration(
                  color: job.iconBgColor,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                child: Icon(job.icon, size: r.sp(20), color: job.iconColor),
              ),
              const Spacer(),
              Flexible(
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(4),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                  child: Text(
                    job.distance,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (job.isSponsored) ...[
            VGapPx(10),
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                key: const Key('job_sponsored_badge'),
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(8),
                  vertical: r.rh(3),
                ),
                decoration: BoxDecoration(
                  color: AppColors.homeNavActive,
                  borderRadius: BorderRadius.circular(r.radiusSm),
                ),
                child: Text(
                  'Sponsored',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(9),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
          VGapPx(12),
          Text(
            job.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          VGapPx(4),
          Text(
            job.subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  job.salaryLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w800,
                    color: AppColors.promoGreen,
                  ),
                ),
              ),
              HGapPx(10),
              if (job.applyAction == JobApplyAction.applyNow)
                FilledButton(
                  onPressed: onApply,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.homeNavActive,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(14),
                      vertical: r.rh(10),
                    ),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                    ),
                  ),
                  child: Text(
                    'Apply Now',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: onApply,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    backgroundColor: AppColors.homeBg,
                    side: BorderSide(color: AppColors.border),
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(12),
                      vertical: r.rh(10),
                    ),
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(r.radiusLg),
                    ),
                  ),
                  icon: Icon(LucideIcons.messageCircle, size: r.sp(14)),
                  label: Text(
                    'WhatsApp',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
