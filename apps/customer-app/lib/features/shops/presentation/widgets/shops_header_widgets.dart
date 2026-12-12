import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class ShopsSectionHeader extends StatelessWidget {
  const ShopsSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.iconColor,
    this.onSeeAll,
    this.showSeeAll = true,
    this.padding,
  });

  final String title;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onSeeAll;
  final bool showSeeAll;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: padding ?? r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: r.sp(16),
              color: iconColor ?? AppColors.brandOrange,
            ),
            HGapPx(6),
          ],
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.figtree(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.2,
              ),
            ),
          ),
          if (showSeeAll)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(4),
                    vertical: r.rh(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'See all',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w600,
                          color: AppColors.homeNavActive,
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronRight,
                        size: r.sp(14),
                        color: AppColors.homeNavActive,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ShopsSearchBar extends StatelessWidget {
  const ShopsSearchBar({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.homePadding.left),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(r.rw(28)),
          child: Ink(
            padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(6), r.rw(6), r.rh(6)),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(r.rw(28)),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: r.rw(8),
                  offset: Offset(0, r.rh(1)),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.search,
                  size: r.iconMd,
                  color: AppColors.textMuted,
                ),
                HGapPx(10),
                Expanded(
                  child: Text(
                    'Search Shops',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
                HGapPx(8),
                InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(r.radiusXl),
                  child: Ink(
                    height: r.rh(36),
                    padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
                    decoration: BoxDecoration(
                      color: AppColors.homeNavActive,
                      borderRadius: BorderRadius.circular(r.radiusXl),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          LucideIcons.search,
                          size: r.sp(14),
                          color: Colors.white,
                        ),
                        HGapPx(5),
                        Text(
                          'Search',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
