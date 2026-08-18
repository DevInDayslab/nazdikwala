import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';

class HomeBrandCard extends StatelessWidget {
  const HomeBrandCard({
    super.key,
    required this.brand,
    this.onTap,
  });

  final HomeBrandItem brand;
  final VoidCallback? onTap;

  static double cardSize(AppResponsive r) => r.rw(72);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = cardSize(r);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Ink(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(4),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Center(
            child: Text(
              brand.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: r.sp(10),
                fontWeight: FontWeight.w800,
                color: brand.accentColor,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
