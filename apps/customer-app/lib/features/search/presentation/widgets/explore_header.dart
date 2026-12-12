import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/location_picker_sheet.dart';
import '../../../home/presentation/widgets/home_folder_tabs.dart';
import '../../../home/presentation/widgets/home_header.dart';

/// Pinned header for Explore and Categories: the folder tabs wrapped around
/// the search bar. It stays at full size while the page scrolls under it.
class ExploreHeaderDelegate extends SliverPersistentHeaderDelegate {
  ExploreHeaderDelegate({
    required this.tabs,
    required this.selectedIndex,
    required this.searchBar,
    required this.extent,
  });

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget searchBar;
  final double extent;

  @override
  double get maxExtent => extent;

  @override
  double get minExtent => extent;

  static double extentFor(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final fieldHeight = scaler.scale(r.sp(14)) * 1.2 + r.rh(14);
    final searchHeight =
        r.rh(4) + (fieldHeight > r.rw(32) ? fieldHeight : r.rw(32)) + 2;
    return HomeTopBar.heightFor(context) +
        r.rh(8) +
        r.rw(HomeFolderTabsPanel.tabHeight) +
        r.rw(24) +
        searchHeight +
        r.rh(12);
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ClipRect(
      child: ColoredBox(
        color: AppColors.homeBg,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Container(
            padding: EdgeInsets.only(top: context.r.rh(8)),
            decoration: BoxDecoration(
              color: AppColors.headerTop,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(context.r.rw(22)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                HomeTopBar(
                  onHero: true,
                  onLocationTap: () => showLocationPickerSheet(context),
                ),
                HomeFolderTabsPanel(
                  minTabWidth: 96,
                  tabs: tabs,
                  selectedIndex: selectedIndex,
                  child: searchBar,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ExploreHeaderDelegate oldDelegate) {
    return extent != oldDelegate.extent ||
        selectedIndex != oldDelegate.selectedIndex ||
        searchBar != oldDelegate.searchBar ||
        tabs.length != oldDelegate.tabs.length;
  }
}
