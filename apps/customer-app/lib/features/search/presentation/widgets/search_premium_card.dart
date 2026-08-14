import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class SearchPremiumCard extends StatelessWidget {
  const SearchPremiumCard({
    super.key,
    this.onUnlockPremium,
    this.onWatchAd,
  });

  final VoidCallback? onUnlockPremium;
  final VoidCallback? onWatchAd;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.searchPremiumPurple,
        borderRadius: BorderRadius.circular(r.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.searchPremiumPurple.withValues(alpha: 0.25),
            blurRadius: r.rw(12),
            offset: Offset(0, r.rh(4)),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned(
            right: r.rw(-8),
            bottom: r.rh(-12),
            child: Icon(
              LucideIcons.crown,
              size: r.sp(72),
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    LucideIcons.crown,
                    size: r.sp(16),
                    color: AppColors.brandOrange,
                  ),
                  HGapPx(8),
                  Expanded(
                    child: Text(
                      'Unlock Premium Benefits',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              VGapPx(6),
              Text(
                'Filter by brand · results beyond 10 km · ad-free',
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withValues(alpha: 0.75),
                  height: 1.35,
                ),
              ),
              VGapPx(14),
              Row(
                children: [
                  Expanded(
                    child: _PremiumButton(
                      label: 'Unlock Premium',
                      filled: true,
                      onPressed: onUnlockPremium,
                    ),
                  ),
                  HGapPx(10),
                  Expanded(
                    child: _PremiumButton(
                      label: 'Watch Ad',
                      filled: false,
                      onPressed: onWatchAd,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumButton extends StatelessWidget {
  const _PremiumButton({
    required this.label,
    required this.filled,
    this.onPressed,
  });

  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: filled
          ? AppColors.brandOrange
          : Colors.white.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(r.radiusMd),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(r.radiusMd),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: r.rh(10)),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
