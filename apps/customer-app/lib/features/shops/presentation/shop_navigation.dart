import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../discovery/application/discovery_provider.dart';

void openShopDetail(BuildContext context, String shopId) {
  if (AppConfig.useApi) {
    final container = ProviderScope.containerOf(context);
    container.read(vendorDetailProvider(shopId).future).ignore();
    container.read(vendorProductsProvider(shopId).future).ignore();
  }
  final router = GoRouter.of(context);
  final path = AppRoutes.shopDetailPath(shopId);
  final open = router.routerDelegate.currentConfiguration.matches;
  // Already the page underneath: go back to it rather than stack a copy.
  if (open.length > 1 && open[open.length - 2].matchedLocation == path) {
    router.pop();
    return;
  }
  context.push(path);
}
