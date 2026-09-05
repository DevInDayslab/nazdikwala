import '../../../core/network/api_client.dart';
import '../../../core/payments/razorpay_checkout.dart';
import 'checkout_order_repository.dart';

Future<void> collectRazorpayForOrder({
  required CheckoutOrderRepository repository,
  required String orderId,
  RazorpayCheckout? checkout,
}) async {
  final session = await repository.createRazorpayOrder(orderId);
  try {
    final result = await (checkout ?? RazorpayCheckout()).open(
      keyId: session.keyId,
      amountMinor: session.amountMinor,
      orderId: session.razorpayOrderId,
      name: 'Nazdikwala',
    );
    await repository.verifyRazorpayPayment(
      orderId: orderId,
      razorpayOrderId:
          result.orderId.isEmpty ? session.razorpayOrderId : result.orderId,
      razorpayPaymentId: result.paymentId,
      razorpaySignature: result.signature,
    );
  } on StateError catch (error) {
    final cancelled = error.message.toLowerCase().contains('cancel');
    throw StateError(
      cancelled
          ? 'Payment was cancelled. You can pay from the order after the shop accepts.'
          : 'Payment failed. You can retry from the order after the shop accepts.',
    );
  } on ApiException catch (error) {
    throw ApiException(
      'Could not verify payment. Try Pay now on the order.',
      statusCode: error.statusCode,
    );
  }
}
