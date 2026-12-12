import 'package:flutter/material.dart';

/// Number of sheets and dialogs open over the app. Native iOS views (the tab
/// bar) show through Flutter overlays, so they hide while this is above zero.
final openPopups = ValueNotifier<int>(0);

class PopupObserver extends NavigatorObserver {
  void _count(Route<dynamic>? route, int delta) {
    if (route is PopupRoute) openPopups.value += delta;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(route, 1);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(route, -1);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _count(route, -1);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _count(oldRoute, -1);
    _count(newRoute, 1);
  }
}
