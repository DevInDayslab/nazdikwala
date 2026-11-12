import '../domain/new_order_request.dart';
import '../domain/order_details.dart';
import '../domain/payment_claim.dart';
import '../domain/rider_assignment.dart';
import '../domain/vendor_order.dart';
import '../../catalog/domain/vendor_product.dart';

class VendorOrderApiSummary {
  const VendorOrderApiSummary({
    required this.id,
    required this.orderNumber,
    required this.orderStatus,
    required this.fulfillmentType,
    required this.totalAmountMinor,
    this.customerName,
    this.customerPhone,
    this.customerPhotoUrl,
    this.itemCount = 0,
    this.itemSummaries = const [],
    this.distanceLabel,
    this.expiresAt,
    this.paymentStatus,
    this.paymentMode,
    this.createdAt,
    this.needsPreparation = true,
  });

  final String id;
  final String orderNumber;
  final String orderStatus;
  final String fulfillmentType;
  final int totalAmountMinor;
  final String? customerName;
  final String? customerPhone;
  final String? customerPhotoUrl;
  final int itemCount;
  final List<String> itemSummaries;
  final String? distanceLabel;
  final DateTime? expiresAt;
  final String? paymentStatus;
  final String? paymentMode;
  final DateTime? createdAt;
  final bool needsPreparation;

  VendorOrderApiSummary copyWith({int? itemCount}) {
    return VendorOrderApiSummary(
      id: id,
      orderNumber: orderNumber,
      orderStatus: orderStatus,
      fulfillmentType: fulfillmentType,
      totalAmountMinor: totalAmountMinor,
      customerName: customerName,
      customerPhone: customerPhone,
      customerPhotoUrl: customerPhotoUrl,
      itemCount: itemCount ?? this.itemCount,
      itemSummaries: itemSummaries,
      distanceLabel: distanceLabel,
      expiresAt: expiresAt,
      paymentStatus: paymentStatus,
      paymentMode: paymentMode,
      createdAt: createdAt,
      needsPreparation: needsPreparation,
    );
  }

  factory VendorOrderApiSummary.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    Map<String, dynamic>? customerMap;
    if (customer is Map<String, dynamic>) {
      customerMap = customer;
    } else if (customer is Map) {
      customerMap = Map<String, dynamic>.from(customer);
    }

    final rawItems = json['itemSummaries'];
    final summaries = <String>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is String) summaries.add(entry);
      }
    }

    return VendorOrderApiSummary(
      id: json['id'] as String? ?? '',
      orderNumber: json['orderNumber'] as String? ?? '',
      orderStatus: json['orderStatus'] as String? ?? 'INITIATED',
      fulfillmentType: json['fulfillmentType'] as String? ?? 'VENDOR_DELIVERY',
      totalAmountMinor: (json['totalAmountMinor'] as num?)?.toInt() ?? 0,
      customerName:
          customerMap?['name'] as String? ?? json['customerName'] as String?,
      customerPhone:
          customerMap?['phone'] as String? ?? json['customerPhone'] as String?,
      customerPhotoUrl:
          customerMap?['imageUrl'] as String? ??
          json['customerPhotoUrl'] as String?,
      itemCount: (json['itemCount'] as num?)?.toInt() ?? summaries.length,
      itemSummaries: summaries,
      distanceLabel:
          json['distance'] as String? ?? json['distanceLabel'] as String?,
      expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
      paymentStatus: json['paymentStatus'] as String?,
      paymentMode: json['paymentMode'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      needsPreparation: json['needsPreparation'] as bool? ?? true,
    );
  }

  VendorOrder toVendorOrder() {
    final name = customerName?.trim().isNotEmpty == true
        ? customerName!.trim()
        : 'Customer';
    return VendorOrder(
      id: id,
      orderNumber: orderNumber.startsWith('#') ? orderNumber : '#$orderNumber',
      customerName: name,
      customerPhotoUrl: customerPhotoUrl,
      itemCount: resolveVendorOrderItemCount(
        itemCount: itemCount,
        itemSummaries: itemSummaries,
      ),
      totalLabel: VendorProduct.formatRupeeMinor(totalAmountMinor),
      status: statusFromApi(orderStatus),
      deliveryType: _deliveryType(fulfillmentType),
      fulfillmentType: fulfillmentType,
      distanceLabel: distanceLabel,
      itemSummaries: itemSummaries,
      acceptWindow: _acceptWindow(),
      expiresAt: expiresAt,
      paymentStatus: paymentStatus,
      paymentMode: paymentMode,
      orderStatus: orderStatus,
      needsPreparation: needsPreparation,
    );
  }

  Duration? _acceptWindow() {
    if (orderStatus != 'PENDING_VENDOR_ACCEPTANCE') return null;
    return remainingAcceptWindow(expiresAt);
  }

  static VendorListOrderStatus statusFromApi(String status) {
    return switch (status) {
      'PENDING_VENDOR_ACCEPTANCE' => VendorListOrderStatus.pending,
      'CONFIRMED' || 'PACKING' => VendorListOrderStatus.preparing,
      'OUT_FOR_DELIVERY' => VendorListOrderStatus.outForDelivery,
      'DELIVERED' || 'COMPLETED' => VendorListOrderStatus.delivered,
      'EXPIRED' => VendorListOrderStatus.notAccepted,
      'CANCELLED' => VendorListOrderStatus.cancelled,
      'REJECTED' => VendorListOrderStatus.rejected,
      _ => VendorListOrderStatus.preparing,
    };
  }

  static VendorOrderDeliveryType _deliveryType(String fulfillmentType) {
    return switch (fulfillmentType) {
      'SELF_PICKUP' => VendorOrderDeliveryType.pickup,
      _ => VendorOrderDeliveryType.delivery,
    };
  }
}

class VendorOrderApiDetail {
  const VendorOrderApiDetail({
    required this.summary,
    required this.items,
    this.taxesMinor = 0,
    this.deliveryAddress,
    this.customerNotes,
    this.riderName,
    this.riderPhone,
    this.paymentMethodLabel,
    this.actions = const [],
    this.platformDeliveryStatus,
    this.platformPartnerName,
    this.pendingRefundId,
    this.deliveryFeeMinor = 0,
  });

  final VendorOrderApiSummary summary;
  final List<VendorOrderApiLineItem> items;
  final int taxesMinor;
  final int deliveryFeeMinor;
  final String? deliveryAddress;
  final String? customerNotes;
  final String? riderName;
  final String? riderPhone;
  final String? paymentMethodLabel;
  final List<String> actions;
  final String? platformDeliveryStatus;
  final String? platformPartnerName;
  final String? pendingRefundId;

  bool get needsVendorPaymentConfirmation {
    if (actions.contains('vendor_confirm_payment')) return true;
    return summary.paymentMode == 'DIRECT_UPI' &&
        (summary.paymentStatus == 'CUSTOMER_MARKED_PAID' ||
            summary.paymentStatus == 'DISPUTED');
  }

  bool get isAwaitingCustomerPayment {
    return summary.paymentMode == 'DIRECT_UPI' &&
        summary.paymentStatus == 'PENDING' &&
        summary.orderStatus == 'CONFIRMED';
  }

  factory VendorOrderApiDetail.fromJson(Map<String, dynamic> json) {
    final bill = json['bill'];
    Map<String, dynamic>? billMap;
    if (bill is Map<String, dynamic>) {
      billMap = bill;
    } else if (bill is Map) {
      billMap = Map<String, dynamic>.from(bill);
    }

    final rawItems = json['items'];
    final items = <VendorOrderApiLineItem>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map<String, dynamic>) {
          items.add(VendorOrderApiLineItem.fromJson(entry));
        } else if (entry is Map) {
          items.add(
            VendorOrderApiLineItem.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final deliveryAddress = json['deliveryAddress'];
    String? addressLabel;
    if (deliveryAddress is String) {
      addressLabel = deliveryAddress;
    } else if (deliveryAddress is Map<String, dynamic>) {
      addressLabel =
          deliveryAddress['addressLine'] as String? ??
          deliveryAddress['label'] as String?;
    } else if (deliveryAddress is Map) {
      final map = Map<String, dynamic>.from(deliveryAddress);
      addressLabel = map['addressLine'] as String? ?? map['label'] as String?;
    }

    final rawActions = json['actions'];
    final actions = <String>[];
    if (rawActions is List) {
      for (final entry in rawActions) {
        if (entry is String) actions.add(entry);
      }
    }

    Map<String, dynamic>? deliveryMap;
    final delivery = json['delivery'];
    if (delivery is Map<String, dynamic>) {
      deliveryMap = delivery;
    } else if (delivery is Map) {
      deliveryMap = Map<String, dynamic>.from(delivery);
    }

    String? pendingRefundId;
    final refunds = json['refunds'];
    if (refunds is List) {
      for (final entry in refunds) {
        if (entry is Map) {
          final map = Map<String, dynamic>.from(entry);
          if (map['status'] == 'PENDING') {
            pendingRefundId = map['id'] as String?;
            break;
          }
        }
      }
    }

    final summary = VendorOrderApiSummary.fromJson(json);
    final resolvedItemCount = resolveVendorOrderItemCount(
      itemCount: summary.itemCount,
      itemSummaries: summary.itemSummaries,
      lineItems: items,
    );

    return VendorOrderApiDetail(
      summary: resolvedItemCount == summary.itemCount
          ? summary
          : summary.copyWith(itemCount: resolvedItemCount),
      items: items,
      taxesMinor: (billMap?['taxAmountMinor'] as num?)?.toInt() ?? 0,
      deliveryFeeMinor: (billMap?['deliveryFeeMinor'] as num?)?.toInt() ?? 0,
      deliveryAddress: addressLabel,
      customerNotes: json['customerNotes'] as String?,
      riderName:
          json['riderName'] as String? ??
          deliveryMap?['partnerName'] as String?,
      riderPhone:
          json['riderPhone'] as String? ??
          deliveryMap?['partnerPhone'] as String?,
      paymentMethodLabel: summaryPaymentLabel(json['paymentMode'] as String?),
      actions: actions,
      platformDeliveryStatus: deliveryMap?['status'] as String?,
      platformPartnerName: deliveryMap?['partnerName'] as String?,
      pendingRefundId: pendingRefundId,
    );
  }

  static String? summaryPaymentLabel(String? paymentMode) {
    return switch (paymentMode) {
      'DIRECT_UPI' => 'UPI',
      'RAZORPAY' => 'Razorpay',
      'COD' => 'Cash on delivery',
      _ => paymentMode,
    };
  }

  NewOrderRequest toNewOrderRequest() {
    final name = summary.customerName?.trim().isNotEmpty == true
        ? summary.customerName!.trim()
        : 'Customer';
    final phone = summary.customerPhone ?? '';
    final isPickup = summary.fulfillmentType == 'SELF_PICKUP';
    return NewOrderRequest(
      customerName: name,
      customerInitials: _initialsFor(name),
      customerPhotoUrl: summary.customerPhotoUrl,
      distanceLabel: isPickup
          ? pickupCollectCopy
          : summary.distanceLabel == null
          ? 'Distance unavailable'
          : '${summary.distanceLabel} away',
      shopDistanceLabel: summary.distanceLabel,
      phoneLabel: _formatPhoneLabel(phone),
      phoneE164: _normalizePhoneE164(phone),
      totalLabel: VendorProduct.formatRupeeMinor(summary.totalAmountMinor),
      deliveryFeeMinor: deliveryFeeMinor,
      totalAmountMinor: summary.totalAmountMinor,
      fulfillmentType: summary.fulfillmentType,
      items: [
        for (final item in items)
          NewOrderLineItem(
            quantity: item.quantity,
            name: item.name,
            priceLabel: VendorProduct.formatRupeeMinor(item.lineTotalMinor),
          ),
      ],
      taxesLabel: VendorProduct.formatRupeeMinor(taxesMinor),
      deliveryAddress: isPickup
          ? pickupAddressCopy
          : deliveryAddress ?? 'Address not available',
      acceptWindow: remainingAcceptWindow(summary.expiresAt),
      expiresAt: summary.expiresAt,
    );
  }

  OrderDetails toOrderDetails() {
    final name = summary.customerName?.trim().isNotEmpty == true
        ? summary.customerName!.trim()
        : 'Customer';
    final phone = summary.customerPhone ?? '';
    final rider = riderName != null && riderName!.trim().isNotEmpty
        ? RiderAssignment(
            name: riderName!,
            contactNumber: riderPhone?.replaceAll(RegExp(r'\D'), '') ?? '',
          )
        : null;

    return OrderDetails(
      orderId: summary.id,
      orderNumber: summary.orderNumber.startsWith('#')
          ? summary.orderNumber
          : '#${summary.orderNumber}',
      orderStatus: summary.orderStatus,
      paymentMode: summary.paymentMode,
      paymentStatus: summary.paymentStatus,
      customerName: name,
      customerInitials: _initialsFor(name),
      customerPhotoUrl: summary.customerPhotoUrl,
      distanceLabel: summary.fulfillmentType == 'SELF_PICKUP'
          ? pickupCollectCopy
          : summary.distanceLabel ?? 'Nearby',
      phoneLabel: _formatPhoneLabel(phone),
      phoneE164: _normalizePhoneE164(phone),
      items: [
        for (final item in items)
          OrderDetailsLineItem(
            quantity: item.quantity,
            name: item.name,
            priceLabel: VendorProduct.formatRupeeMinor(item.lineTotalMinor),
          ),
      ],
      taxesLabel: VendorProduct.formatRupeeMinor(taxesMinor),
      totalLabel: VendorProduct.formatRupeeMinor(summary.totalAmountMinor),
      currentStep: OrderDetails.stepForOrderStatus(
        summary.orderStatus,
        needsPreparation: summary.needsPreparation,
      ),
      deliveryType: VendorOrderApiSummary._deliveryType(
        summary.fulfillmentType,
      ),
      rider: rider,
      fulfillmentTypeCode: summary.fulfillmentType,
      platformDeliveryStatus: platformDeliveryStatus,
      platformPartnerName: platformPartnerName ?? riderName,
      pendingRefundId: pendingRefundId,
      needsPreparation: summary.needsPreparation,
    );
  }

  PaymentClaim toPaymentClaim() {
    final request = toNewOrderRequest();
    return PaymentClaim.fromOrderRequest(
      request,
      orderNumber: summary.orderNumber.startsWith('#')
          ? summary.orderNumber
          : '#${summary.orderNumber}',
      paymentMethodLabel: paymentMethodLabel ?? 'UPI',
    );
  }

}

/// Line-item quantity total when the API omits [itemCount] (common on detail payloads).
int resolveVendorOrderItemCount({
  required int itemCount,
  List<String> itemSummaries = const [],
  List<VendorOrderApiLineItem> lineItems = const [],
}) {
  if (itemCount > 0) return itemCount;
  if (lineItems.isNotEmpty) {
    return lineItems.fold(0, (sum, item) => sum + item.quantity);
  }
  if (itemSummaries.isNotEmpty) return itemSummaries.length;
  return 0;
}

class VendorOrderApiLineItem {
  const VendorOrderApiLineItem({
    required this.name,
    required this.quantity,
    required this.lineTotalMinor,
  });

  final String name;
  final int quantity;
  final int lineTotalMinor;

  factory VendorOrderApiLineItem.fromJson(Map<String, dynamic> json) {
    final unitPrice = (json['unitPriceMinor'] as num?)?.toInt() ?? 0;
    final quantity = (json['quantity'] as num?)?.toInt() ?? 1;
    return VendorOrderApiLineItem(
      name: json['name'] as String? ?? 'Item',
      quantity: quantity,
      lineTotalMinor:
          (json['lineTotalMinor'] as num?)?.toInt() ?? unitPrice * quantity,
    );
  }
}

String _initialsFor(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'NA';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

String _formatPhoneLabel(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) {
    return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
  }
  if (digits.length == 12 && digits.startsWith('91')) {
    final local = digits.substring(2);
    return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
  }
  return phone.isEmpty ? '+91' : phone;
}

String _normalizePhoneE164(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  if (digits.length == 10) return '+91$digits';
  if (digits.startsWith('91') && digits.length == 12) return '+$digits';
  if (phone.startsWith('+')) return phone;
  return '+$digits';
}
