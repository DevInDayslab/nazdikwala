import 'package:customer_app/core/payments/razorpay_checkout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('normalizes 10-digit and +91 phones; skips empty or invalid', () {
    expect(razorpayPrefillContact('9876543210'), '+919876543210');
    expect(razorpayPrefillContact('+91 98765 43210'), '+919876543210');
    expect(razorpayPrefillContact(null), isNull);
    expect(razorpayPrefillContact(''), isNull);
    expect(razorpayPrefillContact('12345'), isNull);
  });
}
