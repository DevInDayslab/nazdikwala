import '../../../core/payments/razorpay_checkout.dart';
import 'checkout_order_repository.dart';

Future<void> collectRazorpayForOrder({
  required CheckoutOrderRepository repository,
  required String orderId,
  RazorpayCheckout? checkout,
  String? contact,
  String? email,
  String? customerName,
}) async {
  final session = await repository.createRazorpayOrder(orderId);
  try {
    final result = await (checkout ?? RazorpayCheckout()).open(
      keyId: session.keyId,
      amountMinor: session.amountMinor,
      orderId: session.razorpayOrderId,
      name: 'Nazdikwala',
      contact: contact,
      email: email,
      customerName: customerName,
    );
    await repository.verifyRazorpayPayment(
      orderId: orderId,
      razorpayOrderId: result.orderId.isEmpty
          ? session.razorpayOrderId
          : result.orderId,
      razorpayPaymentId: result.paymentId,
      razorpaySignature: result.signature,
    );
  } on StateError catch (error) {
    final cancelled = error.message.toLowerCase().contains('cancel');
    throw StateError(
      cancelled
          ? 'Payment was cancelled. Pay now on the order screen to retry.'
          : 'Payment failed. Pay now on the order screen to retry.',
    );
  }
}
