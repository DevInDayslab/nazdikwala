abstract final class CheckoutConstants {
  static const standardDeliveryFee = 49;
}

enum CheckoutPaymentMethod { upi, cards, netbanking }

extension CheckoutPaymentMethodX on CheckoutPaymentMethod {
  String get label => switch (this) {
        CheckoutPaymentMethod.upi => 'UPI',
        CheckoutPaymentMethod.cards => 'Credit / Debit Card',
        CheckoutPaymentMethod.netbanking => 'Netbanking',
      };

  String get shortLabel => switch (this) {
        CheckoutPaymentMethod.upi => 'UPI',
        CheckoutPaymentMethod.cards => 'Card',
        CheckoutPaymentMethod.netbanking => 'Netbanking',
      };

  String get subtitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Pay by any UPI app',
        CheckoutPaymentMethod.cards =>
          'Add and secure cards as per RBI guidelines',
        CheckoutPaymentMethod.netbanking => 'Pay through your bank',
      };

  String get optionTitle => switch (this) {
        CheckoutPaymentMethod.upi => 'Pay with UPI apps',
        CheckoutPaymentMethod.cards => 'Add a new card',
        CheckoutPaymentMethod.netbanking => 'Pay via netbanking',
      };

  String get optionHint => switch (this) {
        CheckoutPaymentMethod.upi =>
          'Complete payment on Razorpay using PhonePe, GPay, or any UPI app.',
        CheckoutPaymentMethod.cards =>
          'Card details are collected securely by Razorpay.',
        CheckoutPaymentMethod.netbanking =>
          'Choose your bank on the Razorpay payment page.',
      };
}
