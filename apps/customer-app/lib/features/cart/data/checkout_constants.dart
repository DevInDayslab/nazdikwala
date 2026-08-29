abstract final class CheckoutConstants {
  static const standardDeliveryFee = 49;
}

enum CheckoutPaymentMethod { upi, cod }

extension CheckoutPaymentMethodX on CheckoutPaymentMethod {
  String get label => switch (this) {
        CheckoutPaymentMethod.upi => 'UPI',
        CheckoutPaymentMethod.cod => 'Cash on delivery',
      };

  String get shortLabel => label;

  String get subtitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Pay the shop directly after they accept',
        CheckoutPaymentMethod.cod => 'Pay in cash when your order is delivered',
      };

  String get optionTitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Direct UPI',
        CheckoutPaymentMethod.cod => 'Cash on delivery',
      };

  String get optionHint => switch (this) {
        CheckoutPaymentMethod.upi =>
          'Payment goes to the shop UPI ID. Nazdikwala does not hold this money.',
        CheckoutPaymentMethod.cod =>
          'Pay the shop in cash at delivery or pickup. Keep exact change ready.',
      };

  String get apiValue => switch (this) {
        CheckoutPaymentMethod.upi => 'DIRECT_UPI',
        CheckoutPaymentMethod.cod => 'COD',
      };
}
