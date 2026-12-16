import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    this.icon,
    required this.title,
    this.subtitle,
    this.onSeeAll,
    this.actionLabel = 'See all',
    this.padding,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onSeeAll;
  final String actionLabel;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: padding ?? r.homePadding.copyWith(top: 0, bottom: 0),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: r.sp(22), color: AppColors.brandOrange),
            HGapPx(8),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline(context),
                ),
                if (subtitle != null) ...[
                  VGapPx(2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption(context),
                  ),
                ],
              ],
            ),
          ),
          if (onSeeAll != null)
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onSeeAll,
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(10),
                    vertical: r.rh(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionLabel,
                        style: AppText.label(
                          context,
                          color: AppColors.brandOrange,
                        ),
                      ),
                      HGapPx(2),
                      Icon(
                        LucideIcons.arrowRight,
                        size: r.sp(14),
                        color: AppColors.brandOrange,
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
