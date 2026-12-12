import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../products/data/product_models.dart';
import '../application/cart_provider.dart';

void goToCart(BuildContext context) {
  context.push(AppRoutes.cart);
}

Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  ProductDetail product, {
  int quantity = 1,
}) async {
  ref.read(cartProvider.notifier).addProduct(product, quantity: quantity);
}
