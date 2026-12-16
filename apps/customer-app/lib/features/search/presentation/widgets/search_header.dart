import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../messages/presentation/widgets/messages_icon_button.dart';
import '../../../profile/presentation/premium_gate.dart';

class SearchHeader extends StatelessWidget {
  const SearchHeader({super.key, required this.city, this.onLocationTap});

  final String city;
  final VoidCallback? onLocationTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Row(
        children: [
          Expanded(
            child: _LocationLabel(city: city, onTap: onLocationTap),
          ),
          const PremiumHeaderButton(),
          const MessagesIconButton(),
        ],
      ),
    );
  }
}

class _LocationLabel extends StatelessWidget {
  const _LocationLabel({required this.city, this.onTap});

  final String city;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Row(
        children: [
          Icon(
            Icons.location_on_rounded,
            size: r.sp(20),
            color: AppColors.brandOrange,
          ),
          HGapPx(6),
          Flexible(
            child: Text(
              city,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.homeNavy,
              ),
            ),
          ),
          HGapPx(2),
          Icon(
            LucideIcons.chevronDown,
            size: r.sp(16),
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon}) : onTap = null;

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(icon, size: r.iconSm, color: AppColors.homeNavActive),
        ),
      ),
    );
  }
}
