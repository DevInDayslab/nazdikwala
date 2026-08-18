import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../messages/presentation/messages_navigation.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({
    super.key,
    this.userName,
  });

  final String? userName;

  static String greetingForTime() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final greeting = greetingForTime();
    final name = userName?.trim();
    final hasName = name != null && name.isNotEmpty;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(6), bottom: 0),
      child: Row(
        children: [
          const AppLogo(sizeFraction: 0.09, showShadow: false),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasName ? '$greeting, $name' : greeting,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                VGapPx(2),
                const HomeBrandTitle(fontSizeDesign: 14),
              ],
            ),
          ),
          _MessagesButton(),
          HGapPx(8),
          _NotificationButton(),
        ],
      ),
    );
  }
}

class HomeLocationPill extends StatelessWidget {
  const HomeLocationPill({
    super.key,
    required this.location,
    this.onTap,
    this.compact = false,
  });

  final String location;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(compact ? 8 : 10),
            vertical: r.rh(compact ? 6 : 8),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.promoGreen,
                AppColors.promoGreen.withValues(alpha: 0.88),
              ],
            ),
            borderRadius: BorderRadius.circular(r.radiusLg),
            boxShadow: [
              BoxShadow(
                color: AppColors.promoGreen.withValues(alpha: 0.28),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(3)),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.mapPin,
                size: r.sp(compact ? 12 : 14),
                color: Colors.white,
              ),
              HGapPx(4),
              Flexible(
                child: Text(
                  location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(compact ? 11 : 12),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              HGapPx(2),
              Icon(
                LucideIcons.chevronDown,
                size: r.sp(compact ? 10 : 12),
                color: Colors.white.withValues(alpha: 0.9),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessagesButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => openMessages(context),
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
          child: Icon(
            LucideIcons.messageCircle,
            size: r.iconSm,
            color: AppColors.homeNavActive,
          ),
        ),
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {},
        customBorder: const CircleBorder(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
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
                  border: Border.fromBorderSide(
                    BorderSide(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomeSectionLabel extends StatelessWidget {
  const HomeSectionLabel({
    super.key,
    required this.title,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            VGapPx(2),
            Text(
              subtitle!,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
