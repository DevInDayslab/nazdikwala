import 'package:flutter/material.dart';

enum OrderCategoryFilter { all, delivery, pickup, bookings, food }

enum OrderActivityType { delivery, pickup, booking }

enum OrderStage { initiated, confirmed, packing, outForDelivery, delivered }

class CustomerFulfillmentStep {
  const CustomerFulfillmentStep({
    required this.stage,
    required this.label,
    this.title,
    this.subtitle = '',
  });

  final OrderStage stage;
  final String label;
  final String? title;
  final String subtitle;

  String get displayTitle => title ?? label;
}

List<CustomerFulfillmentStep> customerFulfillmentSteps({
  required OrderActivityType activityType,
  bool needsPreparation = true,
}) {
  final pickup = activityType == OrderActivityType.pickup;
  return [
    const CustomerFulfillmentStep(
      stage: OrderStage.initiated,
      label: 'Initiated',
      title: 'Order placed',
      subtitle: 'We received your order',
    ),
    const CustomerFulfillmentStep(
      stage: OrderStage.confirmed,
      label: 'Confirmed',
      subtitle: 'Seller accepted the order',
    ),
    if (needsPreparation || pickup)
      CustomerFulfillmentStep(
        stage: OrderStage.packing,
        label: pickup
            ? (needsPreparation ? 'Preparing' : 'Ready for pickup')
            : 'Packing',
        title: pickup
            ? (needsPreparation ? 'Preparing' : 'Ready for pickup')
            : 'Packed',
        subtitle: pickup
            ? (needsPreparation
                  ? 'Shop is preparing your order'
                  : 'Items are ready for pickup')
            : 'Items are being packed',
      ),
    if (!pickup)
      const CustomerFulfillmentStep(
        stage: OrderStage.outForDelivery,
        label: 'Out for Delivery',
        title: 'Out for delivery',
        subtitle: 'Delivery partner is on the way',
      ),
    CustomerFulfillmentStep(
      stage: OrderStage.delivered,
      label: pickup ? 'Picked up' : 'Delivered',
      subtitle: pickup
          ? 'You collected the order'
          : 'Order delivered successfully',
    ),
  ];
}

int customerFulfillmentIndex(
  List<CustomerFulfillmentStep> steps,
  OrderStage current,
) {
  final index = steps.indexWhere((step) => step.stage == current);
  if (index >= 0) return index;
  if (current == OrderStage.packing) {
    final confirmed = steps.indexWhere(
      (step) => step.stage == OrderStage.confirmed,
    );
    return confirmed >= 0 ? confirmed : 0;
  }
  return 0;
}

bool customerFulfillmentLeadingConnector(int stepIndex, int currentIndex) =>
    stepIndex > 0 && currentIndex >= stepIndex;

bool customerFulfillmentTrailingConnector(
  int stepIndex,
  int currentIndex,
  int stepCount,
) => stepIndex < stepCount - 1 && currentIndex > stepIndex;

enum PastOrderStatus { delivered, cancelled, completed }

class OrderLineItem {
  const OrderLineItem({
    required this.quantity,
    required this.name,
    this.note,
    this.isVeg,
    this.unitPrice,
    this.mrp,
    this.lineTotal,
    this.imageUrl,
  });

  final String? imageUrl;
  final int quantity;
  final String name;
  final String? note;
  final bool? isVeg;
  final int? unitPrice;
  final int? mrp;
  final int? lineTotal;

  int? get displayTotal =>
      lineTotal ?? (unitPrice == null ? null : unitPrice! * quantity);
}

class OrderDriver {
  const OrderDriver({
    required this.name,
    required this.vehicleInfo,
    this.photoUrl,
    this.rating,
    this.completedDeliveries,
    this.serviceName,
    this.phone,
  });

  final String name;
  final String vehicleInfo;
  final String? photoUrl;
  final double? rating;
  final int? completedDeliveries;
  final String? serviceName;
  final String? phone;
}

class ActiveOrder {
  const ActiveOrder({
    required this.id,
    required this.orderNumber,
    required this.productName,
    required this.sellerName,
    required this.imageColor,
    required this.placeholderIcon,
    required this.currentStage,
    required this.activityType,
    required this.locality,
    required this.totalAmount,
    required this.placedAt,
    this.imageUrl,
    this.itemCount,
    this.etaMinutes,
    this.statusLabel,
    this.driver,
    this.trackingImageUrl,
    this.showDetailedTracking = false,
    this.deliveredLabel,
    this.savedAmount,
    this.isFood = false,
    this.items = const [],
    this.shopId,
  });

  final String id;
  final String orderNumber;
  final String productName;
  final String sellerName;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final int? itemCount;
  final OrderStage currentStage;
  final int? etaMinutes;
  final String? statusLabel;
  final OrderDriver? driver;
  final String? trackingImageUrl;
  final bool showDetailedTracking;
  final String? deliveredLabel;
  final OrderActivityType activityType;
  final String locality;
  final int totalAmount;
  final DateTime placedAt;
  final int? savedAmount;
  final bool isFood;
  final List<OrderLineItem> items;
  final String? shopId;

  String get fulfillmentLabel => switch (activityType) {
    OrderActivityType.delivery => 'home delivery',
    OrderActivityType.pickup => 'self pickup',
    OrderActivityType.booking => 'service booking',
  };

  ActiveOrder copyWith({
    String? id,
    OrderStage? currentStage,
    int? etaMinutes,
    bool clearEta = false,
    String? statusLabel,
    OrderDriver? driver,
    bool clearDriver = false,
    String? deliveredLabel,
  }) {
    return ActiveOrder(
      id: id ?? this.id,
      orderNumber: orderNumber,
      productName: productName,
      sellerName: sellerName,
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      currentStage: currentStage ?? this.currentStage,
      activityType: activityType,
      locality: locality,
      totalAmount: totalAmount,
      placedAt: placedAt,
      imageUrl: imageUrl,
      itemCount: itemCount,
      etaMinutes: clearEta ? null : etaMinutes ?? this.etaMinutes,
      statusLabel: statusLabel ?? this.statusLabel,
      driver: clearDriver ? null : driver ?? this.driver,
      trackingImageUrl: trackingImageUrl,
      showDetailedTracking: showDetailedTracking,
      deliveredLabel: deliveredLabel ?? this.deliveredLabel,
      savedAmount: savedAmount,
      isFood: isFood,
      items: items,
      shopId: shopId,
    );
  }
}

class OrderReview {
  const OrderReview({
    required this.orderId,
    required this.rating,
    this.comment,
  });

  final String orderId;
  final int rating;
  final String? comment;
}

class OrderReviewInfo {
  const OrderReviewInfo({
    required this.orderId,
    required this.productName,
    required this.sellerName,
    required this.deliveredLabel,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String orderId;
  final String productName;
  final String sellerName;
  final String deliveredLabel;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}

class PastOrder {
  const PastOrder({
    required this.id,
    required this.storeName,
    required this.date,
    required this.itemCount,
    required this.totalAmount,
    required this.imageColor,
    required this.placeholderIcon,
    required this.status,
    required this.activityType,
    required this.locality,
    this.imageUrl,
    this.rating,
    this.savedAmount,
    this.isFood = false,
    this.items = const [],
    this.statusMessage,
    this.shopId,
  });

  final String id;
  final String storeName;
  final DateTime date;
  final int itemCount;
  final int totalAmount;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final int? rating;
  final PastOrderStatus status;
  final OrderActivityType activityType;
  final String locality;
  final int? savedAmount;
  final bool isFood;
  final List<OrderLineItem> items;
  final String? statusMessage;
  final String? shopId;

  bool get isBooking => activityType == OrderActivityType.booking;

  bool get isCancelled => status == PastOrderStatus.cancelled;

  bool get canShowRate => !isCancelled && rating == null;

  String get fulfillmentLabel => switch (activityType) {
    OrderActivityType.delivery => 'home delivery',
    OrderActivityType.pickup => 'self pickup',
    OrderActivityType.booking => 'service booking',
  };

  String get rateLabel =>
      activityType == OrderActivityType.booking ? 'Rate Service' : 'Rate Order';

  String get againLabel =>
      activityType == OrderActivityType.booking ? 'Book Again' : 'Order Again';

  String get resolvedStatusMessage {
    if (statusMessage != null) {
      return statusMessage!;
    }
    final pickup = activityType == OrderActivityType.pickup;
    return switch (status) {
      PastOrderStatus.delivered => pickup ? 'Picked up' : 'Delivered',
      PastOrderStatus.cancelled => 'Cancelled',
      PastOrderStatus.completed => pickup ? 'Picked up' : 'Completed',
    };
  }
}

class PastOrdersStats {
  const PastOrdersStats({
    required this.totalOrders,
    required this.totalSpent,
    required this.totalSaved,
  });

  final int totalOrders;
  final int totalSpent;
  final int totalSaved;
}

enum OrderPaymentMode { razorpay, directUpi, cod }

enum OrderPaymentStatus {
  pending,
  customerMarkedPaid,
  captured,
  vendorConfirmed,
  refunded,
  disputed,
}

enum OrderFulfillmentType {
  selfPickup,
  vendorDelivery,
  partnerDelivery,
  serviceBooking,
}

class OrderBillBreakdown {
  const OrderBillBreakdown({
    required this.subtotal,
    required this.totalAmount,
    this.taxAmount = 0,
    this.deliveryFee = 0,
    this.platformFee = 0,
    this.discountAmount = 0,
  });

  final int subtotal;
  final int taxAmount;
  final int deliveryFee;
  final int platformFee;
  final int discountAmount;
  final int totalAmount;

  int get originalTotal => subtotal + taxAmount + deliveryFee + platformFee;
}

class OrderRefund {
  const OrderRefund({
    required this.id,
    required this.status,
    this.reason,
    this.provider,
  });

  final String id;
  final String status;
  final String? reason;
  final String? provider;

  factory OrderRefund.fromJson(Map<String, dynamic> json) {
    return OrderRefund(
      id: json['id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      reason: json['reason'] as String?,
      provider: json['provider'] as String?,
    );
  }
}

class OrderDispute {
  const OrderDispute({
    required this.id,
    required this.status,
    required this.reason,
    this.createdAt,
    this.resolutionNotes,
  });

  final String id;
  final String status;
  final String reason;
  final DateTime? createdAt;
  final String? resolutionNotes;

  factory OrderDispute.fromJson(Map<String, dynamic> json) {
    return OrderDispute(
      id: json['id'] as String? ?? '',
      status: json['status'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
      resolutionNotes: json['resolutionNotes'] as String?,
    );
  }
}

class OrderDetail {
  const OrderDetail({
    required this.id,
    required this.orderNumber,
    required this.shopId,
    required this.shopName,
    required this.nazdikwalaId,
    required this.locality,
    required this.imageColor,
    required this.placeholderIcon,
    required this.activityType,
    required this.fulfillmentType,
    required this.paymentMode,
    required this.paymentStatus,
    required this.bill,
    required this.items,
    required this.placedAt,
    this.imageUrl,
    this.savedAmount,
    this.deliveryAddress,
    this.customerNotes,
    this.couponLabel,
    this.driver,
    this.currentStage,
    this.pastStatus,
    this.rating,
    this.isVerified = false,
    this.isFood = false,
    this.etaMinutes,
    this.rawOrderStatus,
    this.actions = const [],
    this.shopPhone,
    this.refunds = const [],
    this.disputes = const [],
  });

  final String id;
  final String orderNumber;
  final String shopId;
  final String shopName;
  final String nazdikwalaId;
  final String locality;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final OrderActivityType activityType;
  final OrderFulfillmentType fulfillmentType;
  final OrderPaymentMode paymentMode;
  final OrderPaymentStatus paymentStatus;
  final OrderBillBreakdown bill;
  final List<OrderLineItem> items;
  final DateTime placedAt;
  final int? savedAmount;
  final String? deliveryAddress;
  final String? customerNotes;
  final String? couponLabel;
  final OrderDriver? driver;
  final OrderStage? currentStage;
  final PastOrderStatus? pastStatus;
  final int? rating;
  final bool isVerified;
  final bool isFood;
  final int? etaMinutes;
  final String? rawOrderStatus;
  final List<String> actions;
  final String? shopPhone;
  final List<OrderRefund> refunds;
  final List<OrderDispute> disputes;

  bool get isCancelled =>
      pastStatus == PastOrderStatus.cancelled ||
      rawOrderStatus == 'CANCELLED' ||
      rawOrderStatus == 'REJECTED' ||
      rawOrderStatus == 'EXPIRED';

  bool get isComplete =>
      currentStage == OrderStage.delivered ||
      pastStatus == PastOrderStatus.delivered ||
      pastStatus == PastOrderStatus.completed;

  bool get canRate => isComplete && !isCancelled && rating == null;

  bool get isActive => currentStage != null && !isComplete && !isCancelled;

  String get fulfillmentLabel => switch (fulfillmentType) {
    OrderFulfillmentType.selfPickup => 'Self pickup',
    OrderFulfillmentType.vendorDelivery => 'Shop delivery',
    OrderFulfillmentType.partnerDelivery => 'Gloxal delivery',
    OrderFulfillmentType.serviceBooking => 'Service booking',
  };

  bool get canCancelOrder => actions.contains('cancel_order');

  String get cancelBlockedReason {
    if (canCancelOrder) {
      return '';
    }
    switch (rawOrderStatus) {
      case 'PACKING':
        return 'This order is already being packed';
      case 'OUT_FOR_DELIVERY':
        return 'This order is already out for delivery';
      case 'DELIVERED':
      case 'COMPLETED':
        return 'This order has already been completed';
      case 'CANCELLED':
        return 'This order is already cancelled';
      case 'REJECTED':
        return 'This order was declined by the shop';
      case 'EXPIRED':
        return 'This request has expired';
    }
    if (currentStage == OrderStage.packing) {
      return 'This order is already being packed';
    }
    if (currentStage == OrderStage.outForDelivery) {
      return 'This order is already out for delivery';
    }
    if (isCancelled) {
      return 'This order is already cancelled';
    }
    if (isComplete) {
      return 'This order has already been completed';
    }
    return 'This order can no longer be cancelled';
  }

  bool get canPayRazorpay =>
      paymentMode == OrderPaymentMode.razorpay && actions.contains('pay_now');

  bool get canPayDirectUpi =>
      paymentMode == OrderPaymentMode.directUpi &&
      (actions.contains('open_upi_app') ||
          actions.contains('mark_payment_sent') ||
          (rawOrderStatus == 'CONFIRMED' &&
              paymentStatus == OrderPaymentStatus.pending));

  bool get isPaymentVerificationPending =>
      paymentStatus == OrderPaymentStatus.customerMarkedPaid;

  String get paymentLabel => switch (paymentMode) {
    OrderPaymentMode.razorpay =>
      paymentStatus == OrderPaymentStatus.captured
          ? 'Paid via Razorpay'
          : 'Pay via Razorpay',
    OrderPaymentMode.directUpi => switch (paymentStatus) {
      OrderPaymentStatus.vendorConfirmed => 'Paid via UPI to shop',
      OrderPaymentStatus.customerMarkedPaid =>
        'UPI sent · waiting for shop confirmation',
      OrderPaymentStatus.disputed => 'UPI payment disputed',
      _ => 'Direct UPI to shop',
    },
    OrderPaymentMode.cod => 'Cash on delivery',
  };

  String get paymentStatusLabel => switch (paymentStatus) {
    OrderPaymentStatus.pending =>
      canPayDirectUpi ? 'Pay via UPI' : 'Payment pending',
    OrderPaymentStatus.customerMarkedPaid => 'Waiting for shop confirmation',
    OrderPaymentStatus.captured => 'Payment captured',
    OrderPaymentStatus.vendorConfirmed => 'Shop confirmed payment',
    OrderPaymentStatus.refunded => 'Refunded',
    OrderPaymentStatus.disputed => 'Payment disputed',
  };

  String get statusTitle {
    if (isCancelled) {
      return switch (rawOrderStatus) {
        'REJECTED' => 'Order Declined',
        'EXPIRED' => 'Request Expired',
        _ => 'Order Cancelled',
      };
    }
    if (rawOrderStatus == 'DISPUTED') {
      return 'Payment Disputed';
    }
    if (rawOrderStatus == 'READY_FOR_PICKUP') {
      return 'Ready for Pickup';
    }
    if (rawOrderStatus == 'COMPLETED') {
      return 'Order Completed';
    }
    if (activityType == OrderActivityType.booking && isComplete) {
      return 'Booking Completed';
    }
    if (fulfillmentType == OrderFulfillmentType.selfPickup && isComplete) {
      return 'Order Picked Up';
    }
    return switch (currentStage) {
      OrderStage.initiated =>
        rawOrderStatus == 'PENDING_VENDOR_ACCEPTANCE'
            ? 'Waiting for Shop'
            : 'Order Requested',
      OrderStage.confirmed =>
        isPaymentVerificationPending
            ? 'Payment Verification Pending'
            : 'Order Confirmed',
      OrderStage.packing => 'Packing',
      OrderStage.outForDelivery => 'Out for Delivery',
      OrderStage.delivered => 'Order Delivered',
      null => 'Order Delivered',
    };
  }

  String get locationLine {
    if (fulfillmentType == OrderFulfillmentType.selfPickup) {
      return 'Pickup at | $locality';
    }
    if (activityType == OrderActivityType.booking) {
      return 'Service at | $locality';
    }
    final address = deliveryAddress ?? locality;
    return 'Delivering at | $address';
  }

  int get itemCount => items.fold<int>(0, (sum, item) => sum + item.quantity);

  String get againLabel =>
      activityType == OrderActivityType.booking ? 'Book Again' : 'Reorder';

  OrderDetail copyWith({
    OrderStage? currentStage,
    OrderDriver? driver,
    bool clearDriver = false,
    int? etaMinutes,
    bool clearEta = false,
    int? rating,
  }) {
    return OrderDetail(
      id: id,
      orderNumber: orderNumber,
      shopId: shopId,
      shopName: shopName,
      nazdikwalaId: nazdikwalaId,
      locality: locality,
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      activityType: activityType,
      fulfillmentType: fulfillmentType,
      paymentMode: paymentMode,
      paymentStatus: paymentStatus,
      bill: bill,
      items: items,
      placedAt: placedAt,
      imageUrl: imageUrl,
      savedAmount: savedAmount,
      deliveryAddress: deliveryAddress,
      customerNotes: customerNotes,
      couponLabel: couponLabel,
      driver: clearDriver ? null : driver ?? this.driver,
      currentStage: currentStage ?? this.currentStage,
      pastStatus: pastStatus,
      rating: rating ?? this.rating,
      isVerified: isVerified,
      isFood: isFood,
      etaMinutes: clearEta ? null : etaMinutes ?? this.etaMinutes,
      rawOrderStatus: rawOrderStatus,
      actions: actions,
      shopPhone: shopPhone,
      refunds: refunds,
      disputes: disputes,
    );
  }
}
