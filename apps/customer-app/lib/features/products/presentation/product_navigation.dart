import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

void openProductDetail(BuildContext context, String productId) {
  context.push(AppRoutes.productDetailPath(productId));
}
