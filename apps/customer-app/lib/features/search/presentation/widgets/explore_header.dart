import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_folder_tabs.dart';

/// Pinned Explore header. Fully expanded it shows the folder tabs wrapped
/// around the search bar; as the feed scrolls it fades and settles into a
/// compact strip of the tab labels, and expands again on the way back up.
/// Mirrors the collapse curve of [HomeExploreHeaderDelegate].
class ExploreHeaderDelegate extends SliverPersistentHeaderDelegate {
  ExploreHeaderDelegate({
    required this.tabs,
    required this.selectedIndex,
    required this.searchBar,
    required this.maxExtent,
    required this.minExtent,
    this.vsync,
  });

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final Widget searchBar;

  @override
  final double maxExtent;

  @override
  final double minExtent;

  /// Enables the snap animation when the header floats back in.
  @override
  final TickerProvider? vsync;

  @override
  FloatingHeaderSnapConfiguration? get snapConfiguration => vsync == null
      ? null
      : FloatingHeaderSnapConfiguration(
          curve: Curves.easeOutCubic,
          duration: const Duration(milliseconds: 240),
        );

  static double maxExtentFor(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    final fieldHeight = scaler.scale(r.sp(14)) * 1.2 + r.rh(14);
    final searchHeight =
        r.rh(4) + (fieldHeight > r.rw(32) ? fieldHeight : r.rw(32)) + 2;
    return r.rh(8) + r.rw(92) + r.rw(24) + searchHeight + r.rh(12);
  }

  static double minExtentFor(BuildContext context) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    return r.rh(20) + scaler.scale(r.sp(13)) * 1.2 + r.rh(16);
  }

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
                  scale: 1.0 - (0.08 * t),
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: RepaintBoundary(
                      child: Padding(
                        padding: EdgeInsets.only(top: context.r.rh(8)),
                        child: HomeFolderTabsPanel(
                          tabs: tabs,
                          selectedIndex: selectedIndex,
                          child: searchBar,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (compactOpacity > 0)
              IgnorePointer(
                ignoring: compactOpacity < 0.5,
                child: Opacity(
                  opacity: compactOpacity,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ExploreCompactTabs(
                      tabs: tabs,
                      selectedIndex: selectedIndex,
                      elevated: overlapsContent || t >= 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant ExploreHeaderDelegate oldDelegate) {
    return maxExtent != oldDelegate.maxExtent ||
        minExtent != oldDelegate.minExtent ||
        selectedIndex != oldDelegate.selectedIndex ||
        searchBar != oldDelegate.searchBar ||
        tabs.length != oldDelegate.tabs.length;
  }
}

/// The collapsed state: the tab labels only, as an even segmented row.
class ExploreCompactTabs extends StatelessWidget {
  const ExploreCompactTabs({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    this.elevated = false,
  });

  final List<HomeFolderTab> tabs;
  final int selectedIndex;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(8),
        r.screenPadding.right,
        r.rh(8),
      ),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        boxShadow: elevated
            ? const [
                BoxShadow(
                  color: AppColors.cardShadow,
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Container(
        padding: EdgeInsets.all(r.rw(3)),
        decoration: BoxDecoration(
          color: AppColors.navySoft,
          borderRadius: BorderRadius.circular(r.rw(22)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: tabs[i].onTap,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    padding: EdgeInsets.symmetric(vertical: r.rh(7)),
                    decoration: BoxDecoration(
                      color: i == selectedIndex
                          ? AppColors.navy
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(r.rw(19)),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        tabs[i].label,
                        maxLines: 1,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          height: 1.2,
                          fontWeight: i == selectedIndex
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: i == selectedIndex
                              ? Colors.white
                              : AppColors.navy,
                        ),
                      ),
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
