import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'routes.dart';

enum AppBackDecision { pop, goHome, allowExit }

bool isTabRootPath(String path) {
  return path == AppRoutes.home ||
      path == AppRoutes.search ||
      path == AppRoutes.categories ||
      path == AppRoutes.cart ||
      path == AppRoutes.ordersTab ||
      path == AppRoutes.profile;
}

AppBackDecision decideAppBack({required bool canPop, required String path}) {
  if (canPop) {
    // Popping a non-home tab root can drop the shell and exit the app.
    if (isTabRootPath(path) && path != AppRoutes.home) {
      return AppBackDecision.goHome;
    }
    return AppBackDecision.pop;
  }
  if (path == AppRoutes.home) return AppBackDecision.allowExit;
  return AppBackDecision.goHome;
}

void popOrGoHome(BuildContext context, {bool allowExit = false}) {
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    Navigator.of(context).maybePop();
    return;
  }

  switch (decideAppBack(canPop: router.canPop(), path: router.state.uri.path)) {
    case AppBackDecision.pop:
      router.pop();
    case AppBackDecision.goHome:
      router.go(AppRoutes.home);
    case AppBackDecision.allowExit:
      if (allowExit) {
        SystemNavigator.pop();
      }
  }
}

class PopOrHome extends StatelessWidget {
  const PopOrHome({super.key, required this.child});

  final Widget child;

  /// Screens with somewhere to go back to pop natively, which keeps the iOS
  /// edge swipe working. Only a screen with nothing beneath it (reached with
  /// go, or a tab root) is intercepted and sent home.
  bool _popsNatively(BuildContext context) {
    if (!Navigator.of(context).canPop()) return false;
    try {
      return !isTabRootPath(GoRouterState.of(context).uri.path);
    } catch (_) {
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _popsNatively(context),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        popOrGoHome(context, allowExit: true);
      },
      child: child,
    );
  }
}

/// `extra` passed when an onboarding step goes back to the previous one, so
/// that step doesn't auto-advance again.
const onboardingBackExtra = 'onboarding-back';
