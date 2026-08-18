import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

void openCheckout(BuildContext context, String sellerId) {
  context.push(AppRoutes.checkoutPath(sellerId));
}

void openCheckoutConfirmation(BuildContext context, String sellerId) {
  context.push(AppRoutes.checkoutConfirmationPath(sellerId));
}
