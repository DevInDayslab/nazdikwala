import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';
import '../../../marketplace/presentation/buy_sell_tab.dart';
import 'home_discovery_tabs.dart';

enum HomeTab {
  nearbyDeals('Nearby Deals'),
  topRated('Top Rated'),
  buySell('Buy / Sell'),
  favourites('Favourites'),
  emergency('Emergency');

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
    // extendBody reports the floating bar's height as bottom padding.
    final bottom = MediaQuery.paddingOf(context).bottom + 16;
    return Padding(
      padding: EdgeInsets.only(top: context.r.rw(12), bottom: bottom),
      child: switch (tab) {
        HomeTab.buySell => const BuySellTab(),
        HomeTab.topRated => const TopRatedTab(),
        HomeTab.emergency => const EmergencyTab(),
        _ => const FavouritesTab(),
      },
    );
  }
}
