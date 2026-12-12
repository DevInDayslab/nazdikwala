import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeShopIdField extends StatelessWidget {
  const HomeShopIdField({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.radiusXl),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: r.rw(12),
              vertical: r.rh(12),
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.brandOrange.withValues(alpha: 0.08),
                  AppColors.surface,
                ],
              ),
              borderRadius: BorderRadius.circular(r.radiusXl),
              border: Border.all(
                color: AppColors.brandOrange.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: r.rw(42),
                  height: r.rw(42),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.brandOrange,
                        AppColors.brandOrange.withValues(alpha: 0.85),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(r.radiusMd),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brandOrange.withValues(alpha: 0.3),
                        blurRadius: r.rw(8),
                        offset: Offset(0, r.rh(3)),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'ID',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                HGapPx(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Have a Shop ID?',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(14),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      VGapPx(2),
                      Text(
                        'Jump straight to any verified store',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: r.rw(36),
                  height: r.rw(36),
                  decoration: const BoxDecoration(
                    color: AppColors.brandOrange,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.arrowRight,
                    size: r.iconSm,
                    color: Colors.white,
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
