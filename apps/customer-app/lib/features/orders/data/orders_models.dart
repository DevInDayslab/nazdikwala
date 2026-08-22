import 'package:flutter/material.dart';

enum OrderCategoryFilter { all, delivery, pickup, bookings, food }

enum OrderActivityType { delivery, pickup, booking }

enum OrderStage { initiated, confirmed, packing, outForDelivery, delivered }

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
  });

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
  });

  final String name;
  final String vehicleInfo;
  final String? photoUrl;
  final double? rating;
  final int? completedDeliveries;
  final String? serviceName;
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
  final int? savedAmount;
  final bool isFood;
  final List<OrderLineItem> items;

  String get fulfillmentLabel => switch (activityType) {
    OrderActivityType.delivery => 'home delivery',
    OrderActivityType.pickup => 'self pickup',
    OrderActivityType.booking => 'service booking',
  };

  ActiveOrder copyWith({
    OrderStage? currentStage,
    int? etaMinutes,
    bool clearEta = false,
    String? statusLabel,
    OrderDriver? driver,
    bool clearDriver = false,
    String? deliveredLabel,
  }) {
    return ActiveOrder(
      id: id,
      orderNumber: orderNumber,
      productName: productName,
      sellerName: sellerName,
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      currentStage: currentStage ?? this.currentStage,
      activityType: activityType,
      locality: locality,
      totalAmount: totalAmount,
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

  bool get isBooking => activityType == OrderActivityType.booking;

  bool get isCancelled => status == PastOrderStatus.cancelled;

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
    return switch (status) {
      PastOrderStatus.delivered => 'Delivered',
      PastOrderStatus.cancelled => 'Cancelled',
      PastOrderStatus.completed => 'Completed',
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

  bool get isCancelled => pastStatus == PastOrderStatus.cancelled;

  bool get isComplete =>
      currentStage == OrderStage.delivered ||
      pastStatus == PastOrderStatus.delivered ||
      pastStatus == PastOrderStatus.completed;

  bool get canRate => isComplete && !isCancelled;

  bool get isActive => currentStage != null && !isComplete && !isCancelled;

  String get fulfillmentLabel => switch (fulfillmentType) {
    OrderFulfillmentType.selfPickup => 'Self pickup',
    OrderFulfillmentType.vendorDelivery => 'Shop delivery',
    OrderFulfillmentType.partnerDelivery => 'Nazdikwala delivery',
    OrderFulfillmentType.serviceBooking => 'Service booking',
  };

  String get paymentLabel => switch (paymentMode) {
    OrderPaymentMode.razorpay => 'Paid via Razorpay',
    OrderPaymentMode.directUpi => 'Paid via UPI to shop',
    OrderPaymentMode.cod => 'Cash on delivery',
  };

  String get paymentStatusLabel => switch (paymentStatus) {
    OrderPaymentStatus.pending => 'Payment pending',
    OrderPaymentStatus.captured => 'Payment captured',
    OrderPaymentStatus.vendorConfirmed => 'Shop confirmed payment',
    OrderPaymentStatus.refunded => 'Refunded',
    OrderPaymentStatus.disputed => 'Payment disputed',
  };

  String get statusTitle {
    if (isCancelled) {
      return 'Order Cancelled';
    }
    if (activityType == OrderActivityType.booking && isComplete) {
      return 'Booking Completed';
    }
    if (fulfillmentType == OrderFulfillmentType.selfPickup && isComplete) {
      return 'Order Picked Up';
    }
    return switch (currentStage) {
      OrderStage.initiated => 'Order Requested',
      OrderStage.confirmed => 'Order Confirmed',
      OrderStage.packing => 'Packing',
      OrderStage.outForDelivery => 'Out for Delivery',
      OrderStage.delivered => 'Order Delivered',
      null => 'Order Delivered',
    };
  }

  String get locationLine {
    if (fulfillmentType == OrderFulfillmentType.selfPickup) {
      return 'Pickup at | $shopName, $locality';
    }
    if (activityType == OrderActivityType.booking) {
      return 'Service at | $shopName, $locality';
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
    );
  }
}
