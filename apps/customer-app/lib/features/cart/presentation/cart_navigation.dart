import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';

void goToCart(BuildContext context) {
  final shell = StatefulNavigationShell.maybeOf(context);
  if (shell != null) {
    shell.goBranch(HomeNavItem.cart.index);
    return;
  }
  context.go(AppRoutes.cart);
}
