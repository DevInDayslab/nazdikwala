import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_logo.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    this.location = 'Bhopal, MP',
  });

  final String location;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding,
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.mapPin,
                size: r.iconSm,
                color: AppColors.brandOrange,
              ),
              HGapPx(4),
              Text(
                location,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Icon(
                LucideIcons.chevronDown,
                size: r.sp(14),
                color: AppColors.textPrimary,
              ),
              const Spacer(),
              _NotificationButton(),
            ],
          ),
          VGapPx(16),
          const HomeBrandTitle(fontSizeDesign: 30),
          VGapPx(6),
          Text(
            'Sab milega. Nazdik bhi, duniya bhar se bhi.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: r.rw(40),
          height: r.rw(40),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(
            LucideIcons.bell,
            size: r.iconSm,
            color: AppColors.textPrimary,
          ),
        ),
        Positioned(
          top: r.rh(2),
          right: r.rw(2),
          child: Container(
            width: r.rw(8),
            height: r.rw(8),
            decoration: const BoxDecoration(
              color: AppColors.brandOrange,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
