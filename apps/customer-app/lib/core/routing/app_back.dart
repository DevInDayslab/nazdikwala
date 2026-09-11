import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'routes.dart';

enum AppBackDecision { pop, goHome, allowExit }

bool isAppExitPath(String path) {
  return path == AppRoutes.home ||
      path == AppRoutes.splash ||
      path == AppRoutes.welcome ||
      path == AppRoutes.otp ||
      path.startsWith('/onboarding');
}

bool isTabRootPath(String path) {
  return path == AppRoutes.home ||
      path == AppRoutes.search ||
      path == AppRoutes.categories ||
      path == AppRoutes.cart ||
      path == AppRoutes.profile;
}

AppBackDecision decideAppBack({required bool canPop, required String path}) {
  // Tab roots must not pop the shell (that would leave the app / hit splash).
  if (canPop && !isTabRootPath(path)) return AppBackDecision.pop;
  if (isAppExitPath(path)) return AppBackDecision.allowExit;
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        popOrGoHome(context, allowExit: true);
      },
      child: child,
    );
  }
}
