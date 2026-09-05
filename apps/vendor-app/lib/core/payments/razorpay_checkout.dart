import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

class RazorpayCheckoutResult {
  const RazorpayCheckoutResult({
    required this.paymentId,
    required this.orderId,
    required this.signature,
  });

  final String paymentId;
  final String orderId;
  final String signature;
}

class RazorpayCheckout {
  Future<RazorpayCheckoutResult> open({
    required String keyId,
    required int amountMinor,
    String? orderId,
    String? subscriptionId,
    String name = 'Nazdikwala',
  }) {
    final razorpay = Razorpay();
    final completer = Completer<RazorpayCheckoutResult>();

    void clear() {
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayCheckoutResult(
            paymentId: response.paymentId ?? '',
            orderId: response.orderId ?? orderId ?? '',
            signature: response.signature ?? '',
          ),
        );
      }
      clear();
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError(response.message ?? 'Payment was cancelled'),
        );
      }
      clear();
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});

    razorpay.open({
      'key': keyId,
      'amount': amountMinor,
      'currency': 'INR',
      'name': name,
      if (orderId != null) 'order_id': orderId,
      if (subscriptionId != null) 'subscription_id': subscriptionId,
      'prefill': <String, String>{},
    });

    return completer.future;
  }
}
