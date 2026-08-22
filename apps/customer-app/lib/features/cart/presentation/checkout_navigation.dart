import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';

bool _checkoutNavigationBusy = false;

Future<void> openCheckout(BuildContext context, String sellerId) async {
  if (_checkoutNavigationBusy) return;
  _checkoutNavigationBusy = true;
  try {
    await context.push(AppRoutes.checkoutPath(sellerId));
  } finally {
    _checkoutNavigationBusy = false;
  }
}

Future<void> openCheckoutConfirmation(
  BuildContext context,
  String sellerId, {
  String? orderId,
}) async {
  if (_checkoutNavigationBusy) return;
  _checkoutNavigationBusy = true;
  try {
    await context.push(
      AppRoutes.checkoutConfirmationPath(sellerId, orderId: orderId),
    );
  } finally {
    _checkoutNavigationBusy = false;
  }
}
