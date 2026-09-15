abstract final class CheckoutConstants {
  static const standardDeliveryFee = 49;
}

enum CheckoutPaymentMethod { upi, razorpay, cod }

/// Checkout only offers shop-direct UPI and cash. Razorpay stays on the enum
/// for existing orders, wallet, and events.
const checkoutSelectableMethods = [
  CheckoutPaymentMethod.upi,
  CheckoutPaymentMethod.cod,
];

extension CheckoutPaymentMethodX on CheckoutPaymentMethod {
  String get label => switch (this) {
        CheckoutPaymentMethod.upi => 'UPI',
        CheckoutPaymentMethod.razorpay => 'Razorpay',
        CheckoutPaymentMethod.cod => 'Cash on delivery',
      };

  String get shortLabel => label;

  String get subtitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Pay the shop directly after they accept',
        CheckoutPaymentMethod.razorpay =>
          'Pay securely with card, UPI, or netbanking',
        CheckoutPaymentMethod.cod => 'Pay in cash when your order is delivered',
      };

  String get optionTitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Direct UPI',
        CheckoutPaymentMethod.razorpay => 'Pay with Razorpay',
        CheckoutPaymentMethod.cod => 'Cash on delivery',
      };

  String get optionHint => switch (this) {
        CheckoutPaymentMethod.upi =>
          'Payment goes to the shop UPI ID. Nazdikwala does not hold this money.',
        CheckoutPaymentMethod.razorpay =>
          'Nazdikwala collects this payment. The shop accepts, then fulfills after capture.',
        CheckoutPaymentMethod.cod =>
          'Pay the shop in cash at delivery or pickup. Keep exact change ready.',
      };

  String get apiValue => switch (this) {
        CheckoutPaymentMethod.upi => 'DIRECT_UPI',
        CheckoutPaymentMethod.razorpay => 'RAZORPAY',
        CheckoutPaymentMethod.cod => 'COD',
      };
}
