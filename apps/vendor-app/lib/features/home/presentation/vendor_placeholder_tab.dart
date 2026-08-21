import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';

/// Temporary tab body until feature screens ship.
class VendorPlaceholderTab extends StatelessWidget {
  const VendorPlaceholderTab({
    super.key,
    required this.title,
    required this.icon,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: r.screenPadding,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: r.sp(36), color: AppColors.textMuted),
              VGapPx(12),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(6),
              Text(
                'Coming soon',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared lucide icons for vendor shell tabs.
abstract final class VendorTabIcons {
  static const orders = LucideIcons.clipboardList;
  static const catalog = LucideIcons.layoutGrid;
  static const messages = LucideIcons.messageCircle;
  static const store = LucideIcons.store;
}
