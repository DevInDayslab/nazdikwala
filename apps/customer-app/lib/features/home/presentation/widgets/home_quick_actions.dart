import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({
    super.key,
    this.onEmergencyTap,
    this.onMedicalTap,
    this.onLateNightTap,
    this.onSecondHandTap,
  });

  final VoidCallback? onEmergencyTap;
  final VoidCallback? onMedicalTap;
  final VoidCallback? onLateNightTap;
  final VoidCallback? onSecondHandTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    final actions = [
      _QuickActionData(
        title: 'Emergency',
        subtitle: '24x7 Support',
        icon: LucideIcons.phone,
        backgroundColor: const Color(0xFFFEF2F2),
        iconColor: const Color(0xFFDC2626),
        onTap: onEmergencyTap,
      ),
      _QuickActionData(
        title: 'Medical',
        subtitle: 'Medicines',
        icon: LucideIcons.plus,
        backgroundColor: const Color(0xFFECFDF5),
        iconColor: const Color(0xFF16A34A),
        onTap: onMedicalTap,
      ),
      _QuickActionData(
        title: 'Late Night',
        subtitle: 'We\'re Open',
        icon: LucideIcons.moon,
        backgroundColor: const Color(0xFFF5F3FF),
        iconColor: const Color(0xFF7C3AED),
        onTap: onLateNightTap,
      ),
      _QuickActionData(
        title: 'Second Hand',
        subtitle: 'Sell goods',
        icon: LucideIcons.recycle,
        backgroundColor: const Color(0xFFEFF6FF),
        iconColor: const Color(0xFF2563EB),
        onTap: onSecondHandTap,
      ),
    ];

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) HGapPx(8),
            Expanded(child: _QuickActionTile(data: actions[i])),
          ],
        ],
      ),
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback? onTap;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: data.onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(8),
            vertical: r.rh(10),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: data.iconColor.withValues(alpha: 0.14),
            ),
            boxShadow: [
              BoxShadow(
                color: data.iconColor.withValues(alpha: 0.08),
                blurRadius: r.rw(10),
                offset: Offset(0, r.rh(3)),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: r.rw(36),
                height: r.rw(36),
                decoration: BoxDecoration(
                  color: data.backgroundColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  data.icon,
                  size: r.sp(17),
                  color: data.iconColor,
                ),
              ),
              VGapPx(8),
              Text(
                data.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(10),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              VGapPx(2),
              Text(
                data.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(9),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
