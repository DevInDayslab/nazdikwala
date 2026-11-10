import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../application/customer_main_tab_provider.dart';

/// Runs [child] only while [tab] is the selected bottom-nav branch.
/// Off-tab: optional [placeholder], tickers disabled (no skeleton pulse burn).
class MainTabScope extends ConsumerWidget {
  const MainTabScope({
    super.key,
    required this.tab,
    required this.child,
    this.placeholder,
    this.keepChildWhenInactive = false,
  });

  final HomeNavItem tab;
  final Widget child;
  final Widget? placeholder;

  /// IndexedStack tabs that should stay mounted (e.g. home) but pause tickers.
  final bool keepChildWhenInactive;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = isCustomerMainTabActive(ref, tab);
    final body = active || keepChildWhenInactive
        ? child
        : (placeholder ?? const SizedBox.shrink());
    return TickerMode(enabled: active, child: body);
  }
}
