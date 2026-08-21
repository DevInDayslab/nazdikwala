import 'new_order_request.dart';

class PaymentClaim {
  const PaymentClaim({
    required this.customerFirstName,
    required this.orderNumber,
    required this.paymentMethodLabel,
    required this.totalLabel,
    required this.items,
    required this.taxesLabel,
    required this.deliveryAddress,
  });

  final String customerFirstName;
  final String orderNumber;
  final String paymentMethodLabel;
  final String totalLabel;
  final List<NewOrderLineItem> items;
  final String taxesLabel;
  final String deliveryAddress;

  String get headline => '$customerFirstName marked as paid';

  String get orderMetaLabel => 'Order $orderNumber · via $paymentMethodLabel';

  factory PaymentClaim.fromOrderRequest(
    NewOrderRequest request, {
    String orderNumber = '#1032',
    String paymentMethodLabel = 'GPay',
  }) {
    final firstName = request.customerName.trim().split(RegExp(r'\s+')).first;
    return PaymentClaim(
      customerFirstName: firstName,
      orderNumber: orderNumber,
      paymentMethodLabel: paymentMethodLabel,
      totalLabel: request.totalLabel,
      items: request.items,
      taxesLabel: request.taxesLabel,
      deliveryAddress: request.deliveryAddress,
    );
  }

  /// Sample claim used for UI preview until payment APIs are wired.
  static const preview = PaymentClaim(
    customerFirstName: 'Rahul',
    orderNumber: '#1032',
    paymentMethodLabel: 'GPay',
    totalLabel: '₹450',
    items: [
      NewOrderLineItem(
        quantity: 2,
        name: 'Paneer Butter Masala',
        priceLabel: '₹320',
      ),
      NewOrderLineItem(quantity: 4, name: 'Tandoori Roti', priceLabel: '₹80'),
    ],
    taxesLabel: '₹50',
    deliveryAddress: 'Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal',
  );
}
