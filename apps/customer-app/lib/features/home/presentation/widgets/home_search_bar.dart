import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../visual_search/presentation/visual_search_camera_modal.dart';
import 'home_header.dart';

class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({
    super.key,
    required this.location,
    this.onSearchTap,
    this.onLocationTap,
  });

  final String location;
  final VoidCallback? onSearchTap;
  final VoidCallback? onLocationTap;

  void _openVisualSearch(BuildContext context) {
    VisualSearchCameraModal.show(context);
  }

  void _openSearch(BuildContext context) {
    if (onSearchTap != null) {
      onSearchTap!();
      return;
    }
    context.push(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Container(
        padding: EdgeInsets.all(r.rw(10)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusXl),
          border: Border.all(
            color: AppColors.brandOrange.withValues(alpha: 0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.brandOrange.withValues(alpha: 0.1),
              blurRadius: r.rw(16),
              offset: Offset(0, r.rh(4)),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: r.rw(8),
              offset: Offset(0, r.rh(2)),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                HomeLocationPill(
                  location: location,
                  onTap: onLocationTap,
                  compact: true,
                ),
                const Spacer(),
                _SearchToolButton(
                  icon: LucideIcons.qrCode,
                  onTap: () => _openSearch(context),
                ),
              ],
            ),
            VGapPx(10),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openSearch(context),
                borderRadius: BorderRadius.circular(r.radiusLg),
                child: Ink(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(12),
                    vertical: r.rh(12),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(r.radiusLg),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.search,
                        size: r.iconSm,
                        color: AppColors.homeNavActive,
                      ),
                      HGapPx(10),
                      Expanded(
                        child: Text(
                          'Search products, services & more...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      _SearchToolButton(
                        icon: LucideIcons.camera,
                        onTap: () => _openVisualSearch(context),
                        filled: true,
                      ),
                      HGapPx(6),
                      _SearchToolButton(
                        icon: LucideIcons.mic,
                        onTap: () => _openSearch(context),
                      ),
                    ],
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

class _SearchToolButton extends StatelessWidget {
  const _SearchToolButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(34),
          height: r.rw(34),
          decoration: BoxDecoration(
            color: filled
                ? AppColors.homeNavActive.withValues(alpha: 0.1)
                : AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: filled
                  ? AppColors.homeNavActive.withValues(alpha: 0.2)
                  : AppColors.border,
            ),
          ),
          child: Icon(
            icon,
            size: r.sp(16),
            color: filled ? AppColors.homeNavActive : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
