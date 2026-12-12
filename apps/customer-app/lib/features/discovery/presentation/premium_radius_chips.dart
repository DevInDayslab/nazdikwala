import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/discovery_radius.dart';

class PremiumRadiusChips extends StatelessWidget {
  const PremiumRadiusChips({
    super.key,
    required this.selectedMeters,
    required this.onSelected,
    this.padding,
  });

  final int selectedMeters;
  final ValueChanged<int> onSelected;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: padding ?? r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < kPremiumRadiusOptionsMeters.length; i++) ...[
            if (i > 0) HGapPx(8),
            _RadiusChip(
              meters: kPremiumRadiusOptionsMeters[i],
              isSelected: selectedMeters == kPremiumRadiusOptionsMeters[i],
              onTap: () => onSelected(kPremiumRadiusOptionsMeters[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _RadiusChip extends StatelessWidget {
  const _RadiusChip({
    required this.meters,
    required this.isSelected,
    required this.onTap,
  });

  final int meters;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final km = meters ~/ 1000;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusXl),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(7),
          ),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.homeNavActive : AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusXl),
            border: Border.all(
              color: isSelected ? AppColors.homeNavActive : AppColors.border,
            ),
          ),
          child: Text(
            '$km km',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: isSelected ? Colors.white : AppColors.textPrimary,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
