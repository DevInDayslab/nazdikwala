import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeAiCard extends StatelessWidget {
  const HomeAiCard({
    super.key,
    this.onTap,
  });

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusLg),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(12),
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.homeNavActive,
                  AppColors.homeNavActive.withValues(alpha: 0.88),
                ],
              ),
              borderRadius: BorderRadius.circular(r.radiusLg),
              boxShadow: [
                BoxShadow(
                  color: AppColors.homeNavActive.withValues(alpha: 0.28),
                  blurRadius: r.rw(14),
                  offset: Offset(0, r.rh(4)),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: r.rw(36),
                  height: r.rw(36),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.sparkles,
                    size: r.sp(18),
                    color: Colors.white,
                  ),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ask Nazdi AI',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      VGapPx(2),
                      Text(
                        'Find products, services, jobs & more',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: r.rw(32),
                  height: r.rw(32),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.arrowRight,
                    size: r.sp(16),
                    color: AppColors.homeNavActive,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
