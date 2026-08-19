import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

void openShopCatalogue(BuildContext context, String shopId) {
  context.push(AppRoutes.shopCataloguePath(shopId));
}
