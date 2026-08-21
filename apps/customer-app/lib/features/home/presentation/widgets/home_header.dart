import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../messages/presentation/messages_navigation.dart';

class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, this.onLocationTap});

  final VoidCallback? onLocationTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.homePadding.copyWith(top: r.rh(8), bottom: 0),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _LocationButton(onTap: onLocationTap),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: HomeBrandTitle(fontSizeDesign: 28),
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: _MessagesButton(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationButton extends StatelessWidget {
  const _LocationButton({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('home-location-button'),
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
          child: Icon(
            Icons.location_on_rounded,
            size: r.iconSm,
            color: AppColors.brandOrange,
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

class HomeSectionLabel extends StatelessWidget {
  const HomeSectionLabel({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: r.sp(20),
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
            if (subtitle != null) ...[
              VGapPx(2),
              Text(
                subtitle!,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  height: 1.2,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
