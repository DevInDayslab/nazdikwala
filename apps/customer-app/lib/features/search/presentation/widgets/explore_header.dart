import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/location_picker_sheet.dart';
import '../../../home/presentation/widgets/home_folder_tabs.dart';
import '../../../home/presentation/widgets/home_header.dart';
import '../../../home/presentation/widgets/home_search_bar.dart';

/// Pinned header for Explore and Categories: location and search. Categories
/// also wraps its folder [tabs] around the search bar. It stays at full size while the page scrolls under it.
class ExploreHeaderDelegate extends SliverPersistentHeaderDelegate {
  ExploreHeaderDelegate({
    this.tabs = const [],
    this.selectedIndex = 0,
    required this.searchBar,
    required this.extent,
    this.hidden,
  });

  /// Set to true while the header is scrolled fully out of sight.
  final ValueNotifier<bool>? hidden;

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget searchBar;
  final double extent;

  @override
  double get maxExtent => extent;

  @override
  double get minExtent => extent;

  static double extentFor(BuildContext context, {bool withTabs = false}) {
    final r = context.r;
    return HomeTopBar.heightFor(context) +
        (withTabs ? r.rw(HomeFolderTabsPanel.tabHeight) + r.rw(24) : r.rh(12)) +
        HomeSearchBar.heightFor(context) +
        r.rh(12);
  }

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final gone = shrinkOffset >= extent - 1;
    if (hidden != null && hidden!.value != gone) {
      // Listeners rebuild, which is not allowed in the middle of a layout.
      WidgetsBinding.instance.addPostFrameCallback((_) => hidden!.value = gone);
    }
    return ClipRect(
      child: ColoredBox(
        color: AppColors.homeBg,
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.headerTop,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(context.r.rw(22)),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Same box as on Home, so the row holds still between tabs.
                SizedBox(
                  height: HomeTopBar.heightFor(context),
                  child: HomeTopBar(
                    onHero: true,
                    onLocationTap: () => showLocationPickerSheet(context),
                  ),
                ),
                if (tabs.isEmpty) ...[
                  VGapPx(8),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.r.rw(8)),
                    child: SizedBox(
                      height: HomeSearchBar.heightFor(context),
                      child: searchBar,
                    ),
                  ),
                  VGapPx(12),
                ] else
                  HomeFolderTabsPanel(
                    minTabWidth: 96,
                    tabs: tabs,
                    selectedIndex: selectedIndex,
                    // Same size and side inset as the Home search bar.
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: context.r.rw(8),
                      ),
                      child: SizedBox(
                        height: HomeSearchBar.heightFor(context),
                        child: searchBar,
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

  @override
  bool shouldRebuild(covariant ExploreHeaderDelegate oldDelegate) {
    return extent != oldDelegate.extent ||
        selectedIndex != oldDelegate.selectedIndex ||
        searchBar != oldDelegate.searchBar ||
        tabs.length != oldDelegate.tabs.length;
  }
}
