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
  context.push(AppRoutes.shopDetailPath(shopId));
}
