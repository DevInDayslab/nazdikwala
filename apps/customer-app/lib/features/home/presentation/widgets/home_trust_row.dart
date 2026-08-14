import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeTrustRow extends StatelessWidget {
  const HomeTrustRow({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    final row = Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _TrustItem(
          icon: LucideIcons.shieldCheck,
          label: 'Verified',
          color: AppColors.promoGreen,
        ),
        _TrustItem(
          icon: LucideIcons.tag,
          label: 'Best Prices',
          color: AppColors.textPrimary,
        ),
        _TrustItem(
          icon: LucideIcons.clock,
          label: '24×7',
          color: AppColors.textPrimary,
        ),
      ],
    );

    if (compact) {
      return row;
    }

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: row,
    );
  }
}

class _TrustItem extends StatelessWidget {
  const _TrustItem({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: r.sp(14), color: color),
        HGapPx(5),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
