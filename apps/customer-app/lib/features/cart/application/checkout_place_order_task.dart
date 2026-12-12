import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/app_router.dart';
import '../../auth/application/session_guard.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../data/cart_models.dart';
import 'cart_provider.dart';
import 'checkout_order_repository_provider.dart';
import 'pending_place_order_provider.dart';

class CheckoutPlacePayload {
  const CheckoutPlacePayload({
    required this.sellerId,
    required this.cartLines,
    required this.fulfillmentType,
    required this.paymentMode,
    this.customerAddressId,
    this.fastDelivery = false,
    this.couponCode,
  });

  final String sellerId;
  final List<CartLineItem> cartLines;
  final String fulfillmentType;
  final String paymentMode;
  final String? customerAddressId;
  final bool fastDelivery;
  final String? couponCode;
}

Future<void> completeCheckoutPlaceOrder(
  WidgetRef ref, {
  required String pendingOrderId,
  required CheckoutPlacePayload payload,
}) async {
  if (!AppConfig.useApi) return;

  void showRootMessage(String message) {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  final cartNotifier = ref.read(cartProvider.notifier);
  final pendingNotifier = ref.read(pendingPlaceOrderProvider.notifier);
  final ordersNotifier = ref.read(ordersProvider.notifier);

  try {
    if (!ref.read(onboardingProvider).isAuthenticated) {
      throw const SessionExpiredException();
    }

    await ensureApiSession(ref);
    await cartNotifier.syncSellerCartIfNeeded(
      payload.sellerId,
      lines: payload.cartLines,
    );

    final order = await ref
        .read(checkoutOrderRepositoryProvider)
        .createOrder(
          vendorId: payload.sellerId,
          cartItems: payload.cartLines,
          fulfillmentType: payload.fulfillmentType,
          paymentMode: payload.paymentMode,
          customerAddressId: payload.customerAddressId,
          fastDelivery: payload.fastDelivery,
          couponCode: payload.couponCode,
        );

    pendingNotifier.resolve(pendingOrderId);
    ordersNotifier.replaceStagedOrderId(pendingOrderId, order.id);
    replacePlacedOrderRoute(pendingOrderId, order.id);
    ref.invalidate(orderDetailProvider(order.id));
    unawaited(ref.read(ordersProvider.notifier).refresh());
  } on SessionExpiredException {
    pendingNotifier.fail(pendingOrderId, 'Session expired');
    ordersNotifier.removeStagedOrder(pendingOrderId);
    cartNotifier.restoreSellerItems(payload.cartLines);
    final context = rootNavigatorKey.currentContext;
    if (context != null && context.mounted) {
      await handleSessionExpired(ref, context);
    }
  } on ApiException catch (error) {
    if (error.isUnauthorized) {
      pendingNotifier.fail(pendingOrderId, 'Session expired');
      ordersNotifier.removeStagedOrder(pendingOrderId);
      cartNotifier.restoreSellerItems(payload.cartLines);
      final context = rootNavigatorKey.currentContext;
      if (context != null && context.mounted) {
        await handleSessionExpired(ref, context);
      }
      return;
    }
    pendingNotifier.fail(pendingOrderId, error.message);
    ordersNotifier.removeStagedOrder(pendingOrderId);
    cartNotifier.restoreSellerItems(payload.cartLines);
    showRootMessage(error.message);
  } on Object catch (error) {
    final message = error is ApiException
        ? error.message
        : error.toString().replaceFirst('Exception: ', '');
    pendingNotifier.fail(pendingOrderId, message);
    ordersNotifier.removeStagedOrder(pendingOrderId);
    cartNotifier.restoreSellerItems(payload.cartLines);
    showRootMessage(message);
  }
}
