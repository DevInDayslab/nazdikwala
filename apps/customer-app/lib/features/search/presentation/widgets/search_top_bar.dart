import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class SearchTopBar extends StatelessWidget {
  const SearchTopBar({
    super.key,
    required this.query,
    this.onFavoriteTap,
    this.onChatTap,
  });

  final String query;
  final VoidCallback? onFavoriteTap;
  final VoidCallback? onChatTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: 0),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: r.rw(14),
          vertical: r.rh(12),
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusXl),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: r.rw(10),
              offset: Offset(0, r.rh(3)),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(
              LucideIcons.search,
              size: r.iconSm,
              color: AppColors.textMuted,
            ),
            HGapPx(10),
            Expanded(
              child: Text(
                query,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            GestureDetector(
              onTap: onFavoriteTap,
              child: Icon(
                LucideIcons.heart,
                size: r.iconSm,
                color: AppColors.textMuted,
              ),
            ),
            HGapPx(14),
            GestureDetector(
              onTap: onChatTap,
              child: Icon(
                LucideIcons.messageCircle,
                size: r.iconSm,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
