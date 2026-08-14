import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeAiCard extends StatelessWidget {
  const HomeAiCard({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(14),
        vertical: r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(28),
            height: r.rw(28),
            decoration: const BoxDecoration(
              color: AppColors.homeAiAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              LucideIcons.zap,
              size: r.sp(14),
              color: Colors.white,
            ),
          ),
          HGapPx(10),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
                children: [
                  const TextSpan(text: "Hi! I'm "),
                  TextSpan(
                    text: 'Nazdi AI',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeAiAccent,
                    ),
                  ),
                  const TextSpan(text: ' — need help finding something?'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
