import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

void openShopDetail(BuildContext context, String shopId) {
  context.push(AppRoutes.shopDetailPath(shopId));
}
