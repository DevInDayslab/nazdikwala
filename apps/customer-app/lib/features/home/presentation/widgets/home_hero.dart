import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'home_folder_tabs.dart';
import 'home_header.dart';
import 'home_search_bar.dart';

/// The home hero: an edge-to-edge banner behind the header and tabs. On scroll
/// everything moves up except the search field, which pins under the status
/// bar.
class HomeHeroDelegate extends SliverPersistentHeaderDelegate {
  HomeHeroDelegate._({
    required this.topPadding,
    required this.headerHeight,
    required this.tabsHeight,
    required this.panelGap,
    required this.searchHeight,
    required this.contentHeight,
    required this.side,
    required this.bannerBuilder,
    required this.header,
    required this.tabsBuilder,
    required this.search,
  });

  factory HomeHeroDelegate.of(
    BuildContext context, {
    required Widget Function(double headerInset, double contentHeight)
    bannerBuilder,
    required Widget header,
    required Widget Function(Widget searchSlot) tabsBuilder,
    required Widget search,
    bool showBanner = true,
  }) {
    final r = context.r;
    final scaler = MediaQuery.textScalerOf(context);
    return HomeHeroDelegate._(
      topPadding: MediaQuery.paddingOf(context).top,
      headerHeight: HomeTopBar.heightFor(context),
      tabsHeight: r.rw(HomeFolderTabsPanel.heroTabHeight),
      panelGap: r.rw(8),
      searchHeight: HomeSearchBar.heightFor(context),
      // Matches the 1170x480 shape of the slide artwork.
      contentHeight: showBanner
          ? math.max(r.rw(160), scaler.scale(r.rw(140)))
          : 0,
      side: r.rw(8),
      bannerBuilder: bannerBuilder,
      header: header,
      tabsBuilder: tabsBuilder,
      search: search,
    );
  }

  final double topPadding;
  final double headerHeight;
  final double tabsHeight;
  final double panelGap;
  final double searchHeight;
  final double contentHeight;
  final double side;
  final Widget Function(double headerInset, double contentHeight) bannerBuilder;
  final Widget header;
  final Widget Function(Widget searchSlot) tabsBuilder;
  final Widget search;

  static const _pinGap = 8.0;

  double get _headerInset =>
      topPadding + headerHeight + tabsHeight + panelGap * 2 + searchHeight;

  @override
  double get maxExtent => _headerInset + contentHeight;

  @override
  double get minExtent => topPadding + searchHeight + _pinGap * 2;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = math.max(1.0, maxExtent - minExtent);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final backdrop = ((t - 0.6) / 0.4).clamp(0.0, 1.0);
    final restingTop = topPadding + headerHeight + tabsHeight + panelGap;
    final searchTop = math.max(topPadding + _pinGap, restingTop - shrinkOffset);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: t < 0.7 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              top: -shrinkOffset,
              left: 0,
              right: 0,
              child: bannerBuilder(_headerInset, contentHeight),
            ),
            Positioned(
              top: topPadding - shrinkOffset,
              left: 0,
              right: 0,
              height: headerHeight,
              child: header,
            ),
            Positioned(
              top: topPadding + headerHeight - shrinkOffset,
              left: 0,
              right: 0,
              child: tabsBuilder(SizedBox(height: searchHeight)),
            ),
            Positioned.fill(
              child: IgnorePointer(
                ignoring: backdrop < 0.5,
                child: Opacity(
                  opacity: backdrop,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: searchTop,
              left: side,
              right: side,
              height: searchHeight,
              child: search,
            ),
          ],
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant HomeHeroDelegate oldDelegate) => true;
}
