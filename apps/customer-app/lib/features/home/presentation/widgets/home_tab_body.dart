import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../profile/presentation/profile_screens.dart';

enum HomeTab {
  nearbyDeals('Nearby Deals'),
  globalSearch('Global Search'),
  buySell('Buy / Sell'),
  favourites('Favourites'),
  emergency('Emergency Services');

  const HomeTab(this.title);
  final String title;
}

/// Content under the home hero. Visited tabs stay built so switching back is
/// instant.
class HomeTabBody extends StatefulWidget {
  const HomeTabBody({super.key, required this.tab, required this.deals});

  final HomeTab tab;

  /// The Nearby Deals content.
  final Widget deals;

  @override
  State<HomeTabBody> createState() => _HomeTabBodyState();
}

class _HomeTabBodyState extends State<HomeTabBody> {
  late final Set<HomeTab> _visited = {widget.tab};

  @override
  void didUpdateWidget(covariant HomeTabBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    _visited.add(widget.tab);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final tab in HomeTab.values)
          if (_visited.contains(tab))
            Offstage(
              key: ValueKey(tab),
              offstage: tab != widget.tab,
              child: TickerMode(
                enabled: tab == widget.tab,
                child: AnimatedOpacity(
                  opacity: tab == widget.tab ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: _content(context, tab),
                ),
              ),
            ),
      ],
    );
  }

  Widget _content(BuildContext context, HomeTab tab) {
    if (tab == HomeTab.nearbyDeals) return widget.deals;
    final r = context.r;
    // extendBody reports the floating bar's height as bottom padding.
    final bottom = MediaQuery.paddingOf(context).bottom + 16;
    if (tab == HomeTab.favourites) {
      return Padding(
        padding: EdgeInsets.only(top: r.rw(8), bottom: bottom),
        child: const SavedList(embedded: true),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(32), r.rw(72), r.rw(32), bottom),
      child: Column(
        children: [
          Icon(Icons.schedule_rounded, size: r.rw(40), color: AppColors.navy),
          VGapPx(12),
          Text(
            '${tab.title} is coming soon',
            textAlign: TextAlign.center,
            style: AppText.title(context),
          ),
        ],
      ),
    );
  }
}
