abstract final class CheckoutConstants {
  static const standardDeliveryFee = 49;
  static const defaultCouponCode = 'NAZDIK10';
}

enum CheckoutPaymentMethod { upi }

extension CheckoutPaymentMethodX on CheckoutPaymentMethod {
  String get label => 'UPI';

  String get shortLabel => 'UPI';

  String get subtitle => 'Pay the shop directly after they accept';

  String get optionTitle => 'Direct UPI';

  String get optionHint =>
      'Payment goes to the shop UPI ID. Nazdikwala does not hold this money.';

  String get apiValue => 'DIRECT_UPI';
}
