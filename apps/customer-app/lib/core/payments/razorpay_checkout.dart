import 'dart:async';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../constants/app_constants.dart';

String? razorpayPrefillContact(String? phone) {
  final digits = phone?.replaceAll(RegExp(r'\D'), '') ?? '';
  if (digits.length == 10) {
    return '${AppConstants.countryCode}$digits';
  }
  if (digits.length == 12 && digits.startsWith('91')) {
    return '+$digits';
  }
  return null;
}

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

/// A payment that did not complete, in words fit to show the customer. The
/// gateway's own message is often raw JSON.
class PaymentNotCompleted extends StateError {
  PaymentNotCompleted(int? code)
    : super(switch (code) {
        Razorpay.PAYMENT_CANCELLED => 'Payment cancelled',
        Razorpay.NETWORK_ERROR =>
          'No connection. Check your internet and try again.',
        _ => 'Payment did not go through. Please try again.',
      });

  @override
  String toString() => message;
}

class RazorpayCheckout {
  Future<RazorpayCheckoutResult> open({
    required String keyId,
    required int amountMinor,
    String? orderId,
    String? subscriptionId,
    String name = 'Gloxal',
    String? contact,
    String? email,
    String? customerName,
  }) {
    final razorpay = Razorpay();
    final completer = Completer<RazorpayCheckoutResult>();

    void clear() {
      razorpay.clear();
    }

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse response,
    ) {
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
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (
      PaymentFailureResponse response,
    ) {
      if (!completer.isCompleted) {
        completer.completeError(PaymentNotCompleted(response.code));
      }
      clear();
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});

    final prefillContact = razorpayPrefillContact(contact);
    final prefillEmail = email?.trim() ?? '';
    final prefillName = customerName?.trim() ?? '';

    razorpay.open({
      'key': keyId,
      'amount': amountMinor,
      'currency': 'INR',
      'name': name,
      'description': subscriptionId != null && subscriptionId.isNotEmpty
          ? 'Gloxal Premium'
          : name,
      'order_id': ?orderId,
      'subscription_id': ?subscriptionId,
      'prefill': <String, String>{
        'contact': ?prefillContact,
        if (prefillEmail.isNotEmpty) 'email': prefillEmail,
        if (prefillName.isNotEmpty) 'name': prefillName,
      },
      'theme': {'color': '#F97316'},
    });

    return completer.future;
  }
}
