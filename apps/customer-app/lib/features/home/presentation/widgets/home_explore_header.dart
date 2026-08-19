import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'home_category_row.dart';
import 'home_header.dart';

class HomeExploreHeaderDelegate extends SliverPersistentHeaderDelegate {
  HomeExploreHeaderDelegate({
    required this.items,
    required this.maxExtent,
    required this.minExtent,
    this.title = 'Explore',
    this.subtitle = 'Everything you need, one tap away',
  });

  final List<HomeCategoryItem> items;
  final String title;
  final String? subtitle;

  @override
  final double maxExtent;

  @override
  final double minExtent;

  static double maxExtentFor(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final titleHeight = scaler.scale(r.sp(20)) * 1.2;
    final subtitleHeight = scaler.scale(r.sp(12)) * 1.2;
    return r.rh(6) +
        titleHeight +
        r.rh(2) +
        subtitleHeight +
        r.rh(12) +
        HomeCategoryRow.heightFor(context) +
        r.rh(8);
  }

  List<HomeCategoryItem> get _stripItems => [
    const HomeCategoryItem(
      icon: LucideIcons.house,
      label: 'All',
      iconColor: AppColors.homeNavy,
      iconBgColor: AppColors.background,
    ),
    ...items,
  ];

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = (maxExtent - minExtent).clamp(1.0, double.infinity);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final largeOpacity = (1.0 - t / 0.55).clamp(0.0, 1.0);
    final compactOpacity = ((t - 0.38) / 0.42).clamp(0.0, 1.0);

    return ClipRect(
      child: ColoredBox(
        color: AppColors.homeBg,
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: largeOpacity < 0.2,
              child: Opacity(
                opacity: largeOpacity,
                child: Transform.scale(
                  alignment: Alignment.topCenter,
                  scale: 1.0 - (0.1 * t),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const VGapPx(6),
                        HomeSectionLabel(title: title, subtitle: subtitle),
                        const VGapPx(12),
                        HomeCategoryRow(items: items),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              ignoring: compactOpacity < 0.5,
              child: Opacity(
                opacity: compactOpacity,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: HomeCategoryStrip(items: _stripItems),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant HomeExploreHeaderDelegate oldDelegate) {
    return maxExtent != oldDelegate.maxExtent ||
        minExtent != oldDelegate.minExtent ||
        title != oldDelegate.title ||
        subtitle != oldDelegate.subtitle ||
        items.length != oldDelegate.items.length;
  }
}
