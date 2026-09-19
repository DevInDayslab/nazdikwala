import '../../../core/network/api_url_resolver.dart';

class CheckoutOrderLine {
  const CheckoutOrderLine({
    required this.name,
    required this.quantity,
    required this.lineTotalRupees,
  });

  final String name;
  final int quantity;
  final int lineTotalRupees;

  factory CheckoutOrderLine.fromJson(Map<String, dynamic> json) {
    return CheckoutOrderLine(
      name: json['name'] as String? ?? 'Item',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      lineTotalRupees: _minorToRupees(json['lineTotalMinor']),
    );
  }
}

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
    this.items = const [],
    this.fulfillmentType,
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
  final List<CheckoutOrderLine> items;
  final String? fulfillmentType;

  bool get isDirectUpi => paymentMode == 'DIRECT_UPI';

  bool get isRazorpay => paymentMode == 'RAZORPAY';

  bool get isCod => paymentMode == 'COD';

  bool get isAwaitingAcceptance =>
      orderStatus == 'PENDING_VENDOR_ACCEPTANCE' || orderStatus == 'INITIATED';

  bool get isRejected => orderStatus == 'REJECTED';

  bool get isCancelled =>
      orderStatus == 'CANCELLED' ||
      orderStatus == 'EXPIRED' ||
      orderStatus == 'REJECTED';

  bool get isExpired => orderStatus == 'EXPIRED';

  bool get isDisputed =>
      orderStatus == 'DISPUTED' || paymentStatus == 'DISPUTED';

  bool get isFulfillmentActive =>
      orderStatus == 'PACKING' ||
      orderStatus == 'READY_FOR_PICKUP' ||
      orderStatus == 'OUT_FOR_DELIVERY';

  bool get isCompleted =>
      orderStatus == 'DELIVERED' || orderStatus == 'COMPLETED';

  bool get isTerminal => isCancelled || isCompleted || isDisputed;

  bool get isPaymentUnlocked =>
      isDirectUpi &&
      !hasMarkedPaid &&
      !isTerminal &&
      !isAwaitingAcceptance &&
      (orderStatus == 'CONFIRMED' || actions.contains('open_upi_app')) &&
      (paymentStatus == 'PENDING' ||
          actions.contains('mark_payment_sent') ||
          actions.contains('open_upi_app'));

  bool get canPayRazorpay =>
      isRazorpay &&
      paymentStatus == 'PENDING' &&
      !isTerminal &&
      (actions.contains('pay_now') ||
          isAwaitingAcceptance ||
          orderStatus == 'CONFIRMED');

  bool get hasMarkedPaid =>
      paymentStatus == 'CUSTOMER_MARKED_PAID' ||
      paymentStatus == 'VENDOR_PAYMENT_CONFIRMED' ||
      paymentStatus == 'VENDOR_CONFIRMED' ||
      paymentStatus == 'CAPTURED';

  bool get isPaymentVerificationPending =>
      paymentStatus == 'CUSTOMER_MARKED_PAID';

  bool get isVendorPaymentConfirmed =>
      paymentStatus == 'VENDOR_PAYMENT_CONFIRMED' ||
      paymentStatus == 'VENDOR_CONFIRMED';

  int get totalRupees => (totalAmountMinor / 100).round();

  factory CheckoutOrderDetail.fromApi(Map<String, dynamic> json) {
    final nested = json['order'];
    if (nested is Map && json['id'] == null) {
      final merged = Map<String, dynamic>.from(nested);
      if (json['actions'] is List) {
        merged['actions'] = json['actions'];
      }
      return CheckoutOrderDetail.fromJson(merged);
    }
    return CheckoutOrderDetail.fromJson(json);
  }

  factory CheckoutOrderDetail.fromJson(Map<String, dynamic> json) {
    final confirmation = json['paymentConfirmation'];
    final itemsJson = json['items'];
    final actions = json['actions'] as List<dynamic>? ?? const [];
    return CheckoutOrderDetail(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String? ?? '',
      vendorId: json['vendorId'] as String? ?? json['shopId'] as String? ?? '',
      vendorName:
          json['vendorName'] as String? ??
          json['shopName'] as String? ??
          'Shop',
      orderStatus: json['orderStatus'] as String? ?? 'INITIATED',
      paymentStatus: json['paymentStatus'] as String? ?? 'PENDING',
      paymentMode: json['paymentMode'] as String? ?? 'DIRECT_UPI',
      totalAmountMinor:
          (json['totalAmountMinor'] as num?)?.toInt() ??
          ((json['bill'] as Map?)?['totalAmountMinor'] as num?)?.toInt() ??
          0,
      actions: actions.map((e) => e.toString()).toList(),
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      upiId: json['upiId'] as String?,
      deepLink: json['deepLink'] as String?,
      paymentConfirmation: confirmation is Map
          ? CheckoutPaymentConfirmation.fromJson(
              Map<String, dynamic>.from(confirmation),
            )
          : null,
      items: itemsJson is List
          ? itemsJson
                .whereType<Map>()
                .map(
                  (item) => CheckoutOrderLine.fromJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
      fulfillmentType: json['fulfillmentType'] as String?,
    );
  }

  CheckoutOrderDetail copyWith({
    String? orderStatus,
    String? paymentStatus,
    List<String>? actions,
    String? upiId,
    String? deepLink,
    CheckoutPaymentConfirmation? paymentConfirmation,
    List<CheckoutOrderLine>? items,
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
      items: items ?? this.items,
      fulfillmentType: fulfillmentType,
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
    this.orderNumber,
    this.vendorName,
    this.upiQrUrl,
    this.amount,
  });

  final String orderId;
  final String upiId;
  final String deepLink;
  final int amountMinor;
  final String? orderNumber;
  final String? vendorName;
  final String? upiQrUrl;
  final String? amount;

  factory DirectUpiInstructions.fromJson(Map<String, dynamic> json) {
    return DirectUpiInstructions(
      orderId: json['orderId'] as String,
      upiId: json['upiId'] as String? ?? '',
      deepLink: json['deepLink'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber'] as String?,
      vendorName: json['vendorName'] as String?,
      upiQrUrl: ApiUrlResolver.resolve(json['upiQrUrl'] as String?),
      amount: json['amount'] as String?,
    );
  }
}

int _minorToRupees(dynamic value) {
  if (value is num) {
    return (value / 100).round();
  }
  return 0;
}

class RazorpayOrderSession {
  const RazorpayOrderSession({
    required this.orderId,
    required this.razorpayOrderId,
    required this.amountMinor,
    required this.keyId,
  });

  factory RazorpayOrderSession.fromJson(Map<String, dynamic> json) {
    return RazorpayOrderSession(
      orderId: json['orderId'] as String? ?? '',
      razorpayOrderId: json['razorpayOrderId'] as String? ?? '',
      amountMinor: (json['amountMinor'] as num?)?.toInt() ?? 0,
      keyId: json['keyId'] as String? ?? '',
    );
  }

  final String orderId;
  final String razorpayOrderId;
  final int amountMinor;
  final String keyId;
}
