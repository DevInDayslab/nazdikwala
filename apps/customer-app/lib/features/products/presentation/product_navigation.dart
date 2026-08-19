import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../data/product_models.dart';

void openProductDetail(
  BuildContext context,
  String productId, {
  ProductDetail? product,
}) {
  context.push(AppRoutes.productDetailPath(productId), extra: product);
}
