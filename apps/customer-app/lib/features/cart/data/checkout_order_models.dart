class CheckoutOrderDetail {
  const CheckoutOrderDetail({
    required this.id,
    required this.orderNumber,
    required this.vendorId,
    required this.vendorName,
    required this.orderStatus,
    required this.paymentStatus,
    required this.paymentMode,
    required this.totalAmountMinor,
    required this.actions,
    this.expiresAt,
    this.upiId,
    this.deepLink,
    this.paymentConfirmation,
  });

  final String id;
  final String orderNumber;
  final String vendorId;
  final String vendorName;
  final String orderStatus;
  final String paymentStatus;
  final String paymentMode;
  final int totalAmountMinor;
  final List<String> actions;
  final DateTime? expiresAt;
  final String? upiId;
  final String? deepLink;
  final CheckoutPaymentConfirmation? paymentConfirmation;

  bool get isAwaitingAcceptance =>
      orderStatus == 'PENDING_VENDOR_ACCEPTANCE';

  bool get isPaymentUnlocked =>
      orderStatus == 'CONFIRMED' &&
      paymentMode == 'DIRECT_UPI' &&
      paymentStatus == 'PENDING';

  bool get hasMarkedPaid =>
      paymentStatus == 'CUSTOMER_MARKED_PAID' ||
      paymentStatus == 'VENDOR_PAYMENT_CONFIRMED' ||
      paymentStatus == 'VENDOR_CONFIRMED';

  int get totalRupees => (totalAmountMinor / 100).round();

  factory CheckoutOrderDetail.fromJson(Map<String, dynamic> json) {
    final confirmation = json['paymentConfirmation'];
    return CheckoutOrderDetail(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String? ?? '',
      vendorId: json['vendorId'] as String? ?? '',
      vendorName: json['vendorName'] as String? ??
          json['shopName'] as String? ??
          'Shop',
      orderStatus: json['orderStatus'] as String? ?? 'INITIATED',
      paymentStatus: json['paymentStatus'] as String? ?? 'PENDING',
      paymentMode: json['paymentMode'] as String? ?? 'DIRECT_UPI',
      totalAmountMinor: (json['totalAmountMinor'] as num?)?.toInt() ??
          ((json['bill'] as Map?)?['totalAmountMinor'] as num?)?.toInt() ??
          0,
      actions: (json['actions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      paymentConfirmation: confirmation is Map<String, dynamic>
          ? CheckoutPaymentConfirmation.fromJson(confirmation)
          : null,
    );
  }

  CheckoutOrderDetail copyWith({
    String? orderStatus,
    String? paymentStatus,
    List<String>? actions,
    String? upiId,
    String? deepLink,
    CheckoutPaymentConfirmation? paymentConfirmation,
  }) {
    return CheckoutOrderDetail(
      id: id,
      orderNumber: orderNumber,
      vendorId: vendorId,
      vendorName: vendorName,
      orderStatus: orderStatus ?? this.orderStatus,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMode: paymentMode,
      totalAmountMinor: totalAmountMinor,
      actions: actions ?? this.actions,
      expiresAt: expiresAt,
      upiId: upiId ?? this.upiId,
      deepLink: deepLink ?? this.deepLink,
      paymentConfirmation: paymentConfirmation ?? this.paymentConfirmation,
    );
  }
}

class CheckoutPaymentConfirmation {
  const CheckoutPaymentConfirmation({
    required this.status,
    this.screenshotAssetId,
  });

  final String status;
  final String? screenshotAssetId;

  factory CheckoutPaymentConfirmation.fromJson(Map<String, dynamic> json) {
    return CheckoutPaymentConfirmation(
      status: json['status'] as String? ?? '',
      screenshotAssetId: json['screenshotAssetId'] as String?,
    );
  }
}

class DirectUpiInstructions {
  const DirectUpiInstructions({
    required this.orderId,
    required this.upiId,
    required this.deepLink,
    required this.amountMinor,
    this.vendorName,
    this.upiQrUrl,
  });

  final String orderId;
  final String upiId;
  final String deepLink;
  final int amountMinor;
  final String? vendorName;
  final String? upiQrUrl;

  factory DirectUpiInstructions.fromJson(Map<String, dynamic> json) {
    return DirectUpiInstructions(
      orderId: json['orderId'] as String,
      upiId: json['upiId'] as String? ?? '',
      deepLink: json['deepLink'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      vendorName: json['vendorName'] as String?,
      upiQrUrl: json['upiQrUrl'] as String?,
    );
  }
}
