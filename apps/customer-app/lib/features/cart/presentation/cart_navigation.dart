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
  final notifier = ref.read(cartProvider.notifier);
  final existingName = notifier.conflictingSellerName(product.seller.shopId);
  if (existingName != null) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Replace cart?'),
          content: Text(
            'Your cart has items from $existingName. '
            'Adding from ${product.seller.name} will remove them.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Replace'),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await notifier.replaceCartThenAdd(product, quantity: quantity);
    return;
  }
  notifier.addProduct(product, quantity: quantity);
}
