import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final state = ref.watch(onboardingProvider);
    final name = state.fullName.isNotEmpty ? state.fullName : 'Guest';
    final phone = state.phoneNumber.isNotEmpty
        ? '+91 ${state.phoneNumber}'
        : 'No phone added';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: r.screenPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            VGapPx(16),
            Text(
              'Profile',
              style: GoogleFonts.inter(
                fontSize: r.sp(24),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(20),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(r.rw(16)),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(r.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: r.rw(56),
                    height: r.rw(56),
                    decoration: BoxDecoration(
                      color: AppColors.homeNavActive.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.user,
                      size: r.sp(26),
                      color: AppColors.homeNavActive,
                    ),
                  ),
                  HGapPx(14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(16),
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        VGapPx(4),
                        Text(
                          phone,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            _ProfileTile(
              icon: LucideIcons.mapPin,
              label: 'Saved addresses',
              value: state.city.isNotEmpty ? '${state.city}, MP' : 'Bhopal, MP',
            ),
            _ProfileTile(
              icon: LucideIcons.bell,
              label: 'Notifications',
              value: 'Manage alerts',
            ),
            _ProfileTile(
              icon: LucideIcons.circleHelp,
              label: 'Help & support',
              value: 'FAQs and contact',
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: EdgeInsets.only(bottom: r.rh(10)),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, size: r.iconSm, color: AppColors.homeNavActive),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(2),
                Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            LucideIcons.chevronRight,
            size: r.sp(16),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
