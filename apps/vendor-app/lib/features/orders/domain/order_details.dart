import '../../../core/constants/customer_preview_photos.dart';
import 'new_order_request.dart';
import 'rider_assignment.dart';
import 'vendor_order.dart';

enum OrderFulfillmentStep { accepted, preparing, outForDelivery, delivered }

class OrderDetailsLineItem {
  const OrderDetailsLineItem({
    required this.quantity,
    required this.name,
    required this.priceLabel,
  });

  final int quantity;
  final String name;
  final String priceLabel;

  String get displayName => '${quantity}x $name';
}

class OrderDetails {
  const OrderDetails({
    this.orderId,
    required this.orderNumber,
    this.orderStatus,
    this.paymentMode,
    this.paymentStatus,
    required this.customerName,
    required this.customerInitials,
    required this.distanceLabel,
    required this.phoneLabel,
    required this.phoneE164,
    required this.items,
    required this.taxesLabel,
    required this.totalLabel,
    required this.currentStep,
    required this.deliveryType,
    this.customerPhotoUrl,
    this.rider,
    this.fulfillmentTypeCode,
    this.platformDeliveryStatus,
    this.platformPartnerName,
    this.pendingRefundId,
    this.needsPreparation = true,
  });

  final String? orderId;
  final String orderNumber;
  final String? orderStatus;
  final String? paymentMode;
  final String? paymentStatus;
  final String customerName;
  final String customerInitials;
  final String? customerPhotoUrl;
  final String distanceLabel;
  final String phoneLabel;
  final String phoneE164;
  final List<OrderDetailsLineItem> items;
  final String taxesLabel;
  final String totalLabel;
  final OrderFulfillmentStep currentStep;
  final VendorOrderDeliveryType deliveryType;
  final RiderAssignment? rider;
  final String? fulfillmentTypeCode;
  final String? platformDeliveryStatus;
  final String? platformPartnerName;
  final String? pendingRefundId;
  final bool needsPreparation;

  String get titleLabel => 'Order $orderNumber';

  String get resolvedFulfillmentType =>
      fulfillmentTypeCode ?? vendorFulfillmentTypeFromDelivery(deliveryType);

  String get fulfillmentLabel =>
      vendorFulfillmentLabel(resolvedFulfillmentType);

  String get customerSubtitle => resolvedFulfillmentType == 'SELF_PICKUP'
      ? pickupCollectCopy
      : distanceLabel;

  /// Shop is fulfilling delivery with its own staff (not pickup / platform).
  bool get isShopDelivery => deliveryType == VendorOrderDeliveryType.delivery;

  bool get isDirectUpi => paymentMode == 'DIRECT_UPI';

  bool get isPaymentConfirmed =>
      paymentStatus == 'VENDOR_PAYMENT_CONFIRMED' ||
      paymentStatus == 'VENDOR_CONFIRMED';

  bool get needsVendorPaymentConfirmation =>
      isDirectUpi &&
      (paymentStatus == 'CUSTOMER_MARKED_PAID' || paymentStatus == 'DISPUTED');

  bool get isAwaitingCustomerPayment =>
      isDirectUpi && paymentStatus == 'PENDING' && orderStatus == 'CONFIRMED';

  bool get isPaymentBlockingFulfillment {
    if (!isDirectUpi) return false;
    return !isPaymentConfirmed;
  }

  bool get isTerminal {
    const terminal = {'EXPIRED', 'CANCELLED', 'REJECTED'};
    return terminal.contains(orderStatus);
  }

  /// First timeline row: never-accepted expiry must not read as Accepted.
  String get statusTimelineLabel {
    return switch (orderStatus) {
      'EXPIRED' => 'Not accepted',
      'CANCELLED' => 'Cancelled',
      'REJECTED' => 'Rejected',
      _ => 'Accepted',
    };
  }

  bool get isPickup => resolvedFulfillmentType == 'SELF_PICKUP';

  bool get showPreparingStep => needsPreparation || isPickup;

  bool get showOutForDeliveryStep => !isPickup;

  bool get canMarkReadyForPickup {
    if (isTerminal || isPaymentBlockingFulfillment) return false;
    if (isPickup) {
      return currentStep == OrderFulfillmentStep.accepted;
    }
    if (!needsPreparation) return false;
    return currentStep == OrderFulfillmentStep.accepted ||
        currentStep == OrderFulfillmentStep.preparing;
  }

  bool get canMarkOutForDelivery {
    if (isTerminal || isPaymentBlockingFulfillment) return false;
    if (isPickup) {
      return currentStep == OrderFulfillmentStep.preparing;
    }
    if (!needsPreparation && currentStep == OrderFulfillmentStep.accepted) {
      return true;
    }
    return currentStep == OrderFulfillmentStep.outForDelivery;
  }

  /// Backend status for the primary fulfillment action on the preparing step.
  String? get markReadyApiStatus {
    if (currentStep == OrderFulfillmentStep.accepted) return 'PACKING';
    if (currentStep == OrderFulfillmentStep.preparing && !isPickup) {
      return 'OUT_FOR_DELIVERY';
    }
    return null;
  }

  String get markReadyActionLabel {
    if (currentStep == OrderFulfillmentStep.accepted) {
      return needsPreparation ? 'Start Preparing' : 'Ready for pickup';
    }
    if (currentStep == OrderFulfillmentStep.preparing && !isPickup) {
      return 'Ready for Dispatch';
    }
    return needsPreparation ? 'Start Preparing' : 'Ready for pickup';
  }

  String get preparingStepLabel =>
      needsPreparation ? 'Preparing order' : 'Ready for pickup';

  String get deliveredStepLabel => isPickup ? 'Collected' : 'Delivered';

  String get dispatchActionLabel {
    if (isPickup) return 'Mark collected';
    return 'Mark Out for Delivery';
  }

  String get dispatchApiStatus {
    if (isPickup) return 'DELIVERED';
    if (!needsPreparation && currentStep == OrderFulfillmentStep.accepted) {
      return 'OUT_FOR_DELIVERY';
    }
    return 'DELIVERED';
  }

  /// Rider details are required before dispatch when the shop delivers.
  bool get requiresRiderAssignment => canMarkOutForDelivery && isShopDelivery;

  bool get isPartnerFulfillment => fulfillmentTypeCode == 'PARTNER_DELIVERY';

  bool get canAssignPlatformDelivery {
    if (isTerminal || !isPartnerFulfillment) return false;
    const ready = {'CONFIRMED', 'PACKING'};
    const open = {
      null,
      'PENDING_ASSIGNMENT',
      'FAILED',
      'REJECTED',
      'CANCELLED',
    };
    return ready.contains(orderStatus) && open.contains(platformDeliveryStatus);
  }

  bool get canConfirmDirectUpiRefund => pendingRefundId != null;

  OrderDetails copyWith({
    String? orderId,
    String? orderStatus,
    String? paymentMode,
    String? paymentStatus,
    OrderFulfillmentStep? currentStep,
    VendorOrderDeliveryType? deliveryType,
    String? fulfillmentTypeCode,
    RiderAssignment? rider,
    bool clearRider = false,
    bool? needsPreparation,
  }) {
    return OrderDetails(
      orderId: orderId ?? this.orderId,
      orderNumber: orderNumber,
      orderStatus: orderStatus ?? this.orderStatus,
      paymentMode: paymentMode ?? this.paymentMode,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      customerName: customerName,
      customerInitials: customerInitials,
      customerPhotoUrl: customerPhotoUrl,
      distanceLabel: distanceLabel,
      phoneLabel: phoneLabel,
      phoneE164: phoneE164,
      items: items,
      taxesLabel: taxesLabel,
      totalLabel: totalLabel,
      currentStep: currentStep ?? this.currentStep,
      deliveryType: deliveryType ?? this.deliveryType,
      rider: clearRider ? null : (rider ?? this.rider),
      fulfillmentTypeCode: fulfillmentTypeCode ?? this.fulfillmentTypeCode,
      platformDeliveryStatus: platformDeliveryStatus,
      platformPartnerName: platformPartnerName,
      pendingRefundId: pendingRefundId,
      needsPreparation: needsPreparation ?? this.needsPreparation,
    );
  }

  OrderDetails advanceStep({RiderAssignment? rider}) {
    if (currentStep == OrderFulfillmentStep.accepted) {
      if (!needsPreparation && !isPickup) {
        return copyWith(
          currentStep: OrderFulfillmentStep.outForDelivery,
          rider: rider,
        );
      }
      return copyWith(currentStep: OrderFulfillmentStep.preparing);
    }
    if (currentStep == OrderFulfillmentStep.preparing) {
      if (isPickup) {
        return copyWith(currentStep: OrderFulfillmentStep.delivered);
      }
      return copyWith(currentStep: OrderFulfillmentStep.outForDelivery);
    }
    if (currentStep == OrderFulfillmentStep.outForDelivery) {
      return copyWith(
        currentStep: OrderFulfillmentStep.delivered,
        rider: rider,
      );
    }
    return this;
  }

  /// Sample preparing order matching the order-details mockup.
  static const preview = OrderDetails(
    orderNumber: '#1031',
    customerName: 'Priya Nair',
    customerInitials: 'PN',
    customerPhotoUrl: CustomerPreviewPhotos.priya,
    distanceLabel: '0.8 km',
    phoneLabel: '+91 98123 44556',
    phoneE164: '+919812344556',
    items: [
      OrderDetailsLineItem(
        quantity: 2,
        name: 'Paneer Butter Masala',
        priceLabel: '₹320',
      ),
      OrderDetailsLineItem(
        quantity: 4,
        name: 'Tandoori Roti',
        priceLabel: '₹80',
      ),
    ],
    taxesLabel: '₹20',
    totalLabel: '₹420',
    currentStep: OrderFulfillmentStep.preparing,
    deliveryType: VendorOrderDeliveryType.delivery,
    fulfillmentTypeCode: 'VENDOR_DELIVERY',
  );

  static OrderDetails forListOrder(VendorOrder order) {
    if (order.orderNumber == preview.orderNumber) {
      return preview.copyWith(
        currentStep: stepForOrderStatus(
          order.orderStatus,
          listFallback: order.status,
        ),
        deliveryType: order.deliveryType,
        fulfillmentTypeCode: order.fulfillmentTypeCode,
        needsPreparation: order.needsPreparation,
        orderStatus: order.orderStatus ?? _apiStatusForList(order.status),
        paymentMode: order.paymentMode,
        paymentStatus: order.paymentStatus,
      );
    }

    return OrderDetails(
      orderNumber: order.orderNumber,
      customerName: order.customerName,
      customerInitials: _initialsFor(order.customerName),
      customerPhotoUrl:
          order.customerPhotoUrl ??
          CustomerPreviewPhotos.forName(order.customerName),
      distanceLabel: '1.0 km',
      phoneLabel: '+91 98000 00000',
      phoneE164: '+919800000000',
      items: NewOrderRequest.preview.items
          .map(
            (item) => OrderDetailsLineItem(
              quantity: item.quantity,
              name: item.name,
              priceLabel: item.priceLabel,
            ),
          )
          .toList(growable: false),
      taxesLabel: '₹20',
      totalLabel: order.totalLabel,
      currentStep: stepForOrderStatus(
        order.orderStatus,
        listFallback: order.status,
      ),
      deliveryType: order.deliveryType,
      fulfillmentTypeCode: order.fulfillmentTypeCode,
      needsPreparation: order.needsPreparation,
      orderStatus: order.orderStatus ?? _apiStatusForList(order.status),
      paymentMode: order.paymentMode,
      paymentStatus: order.paymentStatus,
    );
  }

  static OrderFulfillmentStep stepForOrderStatus(
    String? orderStatus, {
    VendorListOrderStatus? listFallback,
  }) {
    if (orderStatus != null) {
      return switch (orderStatus) {
        'PENDING_VENDOR_ACCEPTANCE' => OrderFulfillmentStep.accepted,
        'CONFIRMED' => OrderFulfillmentStep.accepted,
        'PACKING' => OrderFulfillmentStep.preparing,
        'OUT_FOR_DELIVERY' => OrderFulfillmentStep.outForDelivery,
        'DELIVERED' || 'COMPLETED' => OrderFulfillmentStep.delivered,
        'EXPIRED' || 'CANCELLED' || 'REJECTED' => OrderFulfillmentStep.accepted,
        _ => OrderFulfillmentStep.preparing,
      };
    }
    if (listFallback != null) {
      return _stepForListStatus(listFallback);
    }
    return OrderFulfillmentStep.accepted;
  }

  static OrderDetails fromVendorOrder(VendorOrder order) {
    final name = order.customerName.trim().isEmpty
        ? 'Customer'
        : order.customerName.trim();
    final apiStatus = order.orderStatus ?? _apiStatusForList(order.status);
    return OrderDetails(
      orderId: order.id,
      orderNumber: order.orderNumber.startsWith('#')
          ? order.orderNumber
          : '#${order.orderNumber}',
      orderStatus: apiStatus,
      paymentMode: order.paymentMode,
      paymentStatus: order.paymentStatus,
      customerName: name,
      customerInitials: _initialsFor(name),
      customerPhotoUrl: order.customerPhotoUrl,
      distanceLabel: order.fulfillmentTypeCode == 'SELF_PICKUP'
          ? pickupCollectCopy
          : order.distanceLabel ?? 'Nearby',
      phoneLabel: '',
      phoneE164: '',
      items: [
        for (final summary in order.itemSummaries) _itemFromSummary(summary),
      ],
      taxesLabel: '—',
      totalLabel: order.totalLabel,
      currentStep: stepForOrderStatus(
        order.orderStatus,
        listFallback: order.status,
      ),
      deliveryType: order.deliveryType,
      fulfillmentTypeCode: order.fulfillmentTypeCode,
      needsPreparation: order.needsPreparation,
    );
  }

  static String _apiStatusForList(VendorListOrderStatus status) {
    return switch (status) {
      VendorListOrderStatus.pending => 'PENDING_VENDOR_ACCEPTANCE',
      VendorListOrderStatus.preparing => 'CONFIRMED',
      VendorListOrderStatus.outForDelivery => 'OUT_FOR_DELIVERY',
      VendorListOrderStatus.delivered => 'DELIVERED',
      VendorListOrderStatus.notAccepted => 'EXPIRED',
      VendorListOrderStatus.cancelled => 'CANCELLED',
      VendorListOrderStatus.rejected => 'REJECTED',
    };
  }

  static OrderDetailsLineItem _itemFromSummary(String summary) {
    final match = RegExp(r'^(\d+)x\s+(.+)$').firstMatch(summary.trim());
    if (match == null) {
      return OrderDetailsLineItem(quantity: 1, name: summary, priceLabel: '');
    }
    return OrderDetailsLineItem(
      quantity: int.parse(match.group(1)!),
      name: match.group(2)!,
      priceLabel: '',
    );
  }

  static OrderFulfillmentStep _stepForListStatus(VendorListOrderStatus status) {
    return switch (status) {
      VendorListOrderStatus.pending => OrderFulfillmentStep.accepted,
      VendorListOrderStatus.preparing => OrderFulfillmentStep.preparing,
      VendorListOrderStatus.outForDelivery =>
        OrderFulfillmentStep.outForDelivery,
      VendorListOrderStatus.delivered => OrderFulfillmentStep.delivered,
      VendorListOrderStatus.notAccepted ||
      VendorListOrderStatus.cancelled ||
      VendorListOrderStatus.rejected => OrderFulfillmentStep.accepted,
    };
  }

  static String _initialsFor(String name) {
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
}
