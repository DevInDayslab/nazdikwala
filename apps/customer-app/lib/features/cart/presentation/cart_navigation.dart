import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../products/data/product_models.dart';
import '../application/cart_provider.dart';

void goToCart(BuildContext context) {
  final shell = StatefulNavigationShell.maybeOf(context);
  if (shell != null) {
    shell.goBranch(HomeNavItem.cart.index);
    return;
  }
  context.go(AppRoutes.cart);
}

Future<void> addProductToCart(
  BuildContext context,
  WidgetRef ref,
  ProductDetail product, {
  int quantity = 1,
}) async {
  ref.read(cartProvider.notifier).addProduct(product, quantity: quantity);
}
