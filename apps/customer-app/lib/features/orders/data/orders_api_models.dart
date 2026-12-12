import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/orders_models.dart';

class OrdersApiMapper {
  static ActiveOrder toActiveOrder(Map<String, dynamic> json) {
    final vendorId = json['vendorId'] as String? ?? '';
    final status = json['orderStatus'] as String? ?? 'INITIATED';
    final paymentStatus = json['paymentStatus'] as String?;
    final statusLabel = _statusLabel(
      status,
      paymentStatus: paymentStatus,
      fulfillmentType: json['fulfillmentType'] as String?,
      needsPreparation: json['needsPreparation'] as bool? ?? true,
    );
    final placedAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    return ActiveOrder(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String? ?? '',
      productName: json['vendorName'] as String? ?? 'Order',
      sellerName: json['vendorName'] as String? ?? 'Shop',
      imageColor: _colorFor(vendorId),
      placeholderIcon: LucideIcons.package,
      currentStage: _stageFor(status),
      activityType: _activityType(json['fulfillmentType'] as String?),
      locality: 'Near you',
      totalAmount: _minorToRupee(json['totalAmountMinor']),
      placedAt: placedAt,
      statusLabel: statusLabel,
      showDetailedTracking: _isTrackable(status),
      shopId: vendorId.isEmpty ? null : vendorId,
      itemCount: (json['itemCount'] as num?)?.toInt(),
      isFood: json['needsPreparation'] as bool? ?? true,
    );
  }

  static PastOrder toPastOrder(Map<String, dynamic> json) {
    final vendorId = json['vendorId'] as String? ?? '';
    final status = json['orderStatus'] as String? ?? 'COMPLETED';
    final fulfillmentType = json['fulfillmentType'] as String?;
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    return PastOrder(
      id: json['id'] as String,
      storeName: json['vendorName'] as String? ?? 'Shop',
      date: createdAt,
      // 0 = not reported; the card then leaves the count out.
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 0,
      totalAmount: _minorToRupee(json['totalAmountMinor']),
      imageColor: _colorFor(vendorId),
      placeholderIcon: LucideIcons.package,
      status: _pastStatus(status),
      activityType: _activityType(fulfillmentType),
      locality: 'Near you',
      shopId: vendorId.isEmpty ? null : vendorId,
      statusMessage: _statusLabel(status, fulfillmentType: fulfillmentType),
      rating: (json['rating'] as num?)?.toInt(),
    );
  }

  static OrderStage _stageFor(String status) {
    return switch (status) {
      'INITIATED' || 'PENDING_VENDOR_ACCEPTANCE' => OrderStage.initiated,
      'CONFIRMED' || 'DISPUTED' => OrderStage.confirmed,
      'PACKING' || 'READY_FOR_PICKUP' => OrderStage.packing,
      'OUT_FOR_DELIVERY' => OrderStage.outForDelivery,
      'DELIVERED' || 'COMPLETED' => OrderStage.delivered,
      _ => OrderStage.confirmed,
    };
  }

  static bool _isTrackable(String status) {
    return !{
      'CANCELLED',
      'REJECTED',
      'EXPIRED',
      'DELIVERED',
      'COMPLETED',
    }.contains(status);
  }

  static String _statusLabel(
    String status, {
    String? paymentStatus,
    String? fulfillmentType,
    bool needsPreparation = true,
  }) {
    if (status == 'CONFIRMED') {
      return paymentStatusLabel(paymentStatus);
    }
    final pickup = fulfillmentType == 'SELF_PICKUP';
    return switch (status) {
      'PENDING_VENDOR_ACCEPTANCE' => 'Waiting for shop',
      'PACKING' =>
        pickup
            ? (needsPreparation ? 'Preparing your order' : 'Ready for pickup')
            : 'Packing your order',
      'READY_FOR_PICKUP' => 'Ready for pickup',
      'OUT_FOR_DELIVERY' => 'Out for delivery',
      'DELIVERED' => pickup ? 'Picked up' : 'Delivered',
      'COMPLETED' => pickup ? 'Picked up' : 'Completed',
      'DISPUTED' => 'Payment disputed',
      'CANCELLED' => 'Cancelled',
      'REJECTED' => 'Shop declined',
      'EXPIRED' => 'Request expired',
      _ => 'Order update',
    };
  }

  static String paymentStatusLabel(String? paymentStatus) {
    return switch (paymentStatus) {
      'CUSTOMER_MARKED_PAID' => 'Waiting for shop payment confirmation',
      'VENDOR_PAYMENT_CONFIRMED' || 'VENDOR_CONFIRMED' => 'Payment confirmed',
      'DISPUTED' => 'Payment disputed',
      'PENDING' => 'Pay via UPI',
      'CAPTURED' => 'Payment captured',
      _ => 'Payment update',
    };
  }

  static PastOrderStatus _pastStatus(String status) {
    return switch (status) {
      'CANCELLED' || 'REJECTED' || 'EXPIRED' => PastOrderStatus.cancelled,
      'DELIVERED' || 'COMPLETED' => PastOrderStatus.delivered,
      _ => PastOrderStatus.completed,
    };
  }

  static OrderActivityType _activityType(String? fulfillmentType) {
    return switch (fulfillmentType) {
      'SELF_PICKUP' => OrderActivityType.pickup,
      'VENDOR_DELIVERY' || 'PARTNER_DELIVERY' => OrderActivityType.delivery,
      _ => OrderActivityType.delivery,
    };
  }

  static int _minorToRupee(dynamic value) {
    if (value is num) {
      return (value / 100).round();
    }
    return 0;
  }

  static Color _colorFor(String seed) {
    final hash = seed.codeUnits.fold<int>(0, (sum, unit) => sum + unit);
    const palette = [
      Color(0xFF7C2D12),
      Color(0xFF065F46),
      Color(0xFF334155),
      Color(0xFF7C3AED),
      Color(0xFF1D4ED8),
      Color(0xFFBE123C),
    ];
    return palette[hash % palette.length];
  }

  static OrderDetail toOrderDetail(Map<String, dynamic> json) {
    final vendorId =
        json['vendorId'] as String? ?? json['shopId'] as String? ?? '';
    final orderStatus = json['orderStatus'] as String? ?? 'INITIATED';
    final paymentStatus = json['paymentStatus'] as String? ?? 'PENDING';
    final fulfillmentType = json['fulfillmentType'] as String?;
    final bill = json['bill'] as Map<String, dynamic>? ?? {};
    final itemsJson = json['items'] as List<dynamic>? ?? [];
    final placedAt =
        DateTime.tryParse(
          json['placedAt'] as String? ?? json['createdAt'] as String? ?? '',
        ) ??
        DateTime.now();

    final isTerminal = {
      'CANCELLED',
      'REJECTED',
      'EXPIRED',
      'DELIVERED',
      'COMPLETED',
    }.contains(orderStatus);

    final isCancelled = {
      'CANCELLED',
      'REJECTED',
      'EXPIRED',
    }.contains(orderStatus);

    OrderStage? currentStage;
    PastOrderStatus? pastStatus;
    if (isTerminal) {
      pastStatus = isCancelled
          ? PastOrderStatus.cancelled
          : PastOrderStatus.delivered;
      if (orderStatus == 'COMPLETED') {
        pastStatus = PastOrderStatus.completed;
      }
    } else {
      currentStage = _stageFor(orderStatus);
    }

    final riderName =
        json['riderName'] as String? ??
        (json['delivery'] is Map
            ? (json['delivery'] as Map)['partnerName'] as String?
            : null);
    final riderPhone =
        json['riderPhone'] as String? ??
        (json['delivery'] is Map
            ? (json['delivery'] as Map)['partnerPhone'] as String?
            : null);
    OrderDriver? driver;
    if (riderName != null && riderName.isNotEmpty) {
      driver = OrderDriver(
        name: riderName,
        vehicleInfo: 'Delivery partner',
        phone: riderPhone,
      );
    }

    return OrderDetail(
      id: json['id'] as String,
      orderNumber: json['orderNumber'] as String? ?? '',
      shopId: vendorId,
      shopName:
          json['shopName'] as String? ??
          json['vendorName'] as String? ??
          'Shop',
      nazdikwalaId: json['nazdikwalaId'] as String? ?? '',
      shopPhone: json['shopPhone'] as String?,
      locality: json['locality'] as String? ?? 'Near you',
      imageColor: _colorFor(vendorId),
      placeholderIcon: LucideIcons.package,
      imageUrl: json['imageUrl'] as String?,
      activityType: _activityType(fulfillmentType),
      fulfillmentType: _fulfillmentType(fulfillmentType),
      paymentMode: _paymentMode(json['paymentMode'] as String?),
      paymentStatus: _paymentStatus(paymentStatus),
      bill: OrderBillBreakdown(
        subtotal: _minorToRupee(bill['subtotalMinor']),
        taxAmount: _minorToRupee(bill['taxAmountMinor']),
        deliveryFee: _minorToRupee(bill['deliveryFeeMinor']),
        platformFee: _minorToRupee(bill['platformFeeMinor']),
        discountAmount: _minorToRupee(bill['discountAmountMinor']),
        totalAmount: _minorToRupee(
          bill['totalAmountMinor'] ?? json['totalAmountMinor'],
        ),
      ),
      items: itemsJson.map((item) {
        final map = item as Map<String, dynamic>;
        return OrderLineItem(
          quantity: (map['quantity'] as num?)?.toInt() ?? 1,
          name: map['name'] as String? ?? 'Item',
          note: map['note'] as String?,
          isVeg: map['isVeg'] as bool?,
          unitPrice: _minorToRupee(map['unitPriceMinor']),
          mrp: _minorToRupee(map['mrpMinor']),
          lineTotal: _minorToRupee(map['lineTotalMinor']),
          imageUrl: map['imageUrl'] as String?,
        );
      }).toList(),
      placedAt: placedAt,
      savedAmount: _minorToRupee(json['discountAmountMinor']),
      deliveryAddress: json['deliveryAddress'] as String?,
      customerNotes: json['customerNotes'] as String?,
      couponLabel: json['couponLabel'] as String?,
      driver: driver,
      currentStage: currentStage,
      pastStatus: pastStatus,
      rating: (json['rating'] as num?)?.toInt(),
      isVerified: true,
      rawOrderStatus: orderStatus,
      isFood: json['needsPreparation'] as bool? ?? true,
      actions: (json['actions'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      refunds: (json['refunds'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => OrderRefund.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      disputes: (json['disputes'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => OrderDispute.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  static OrderFulfillmentType _fulfillmentType(String? value) {
    return switch (value) {
      'SELF_PICKUP' => OrderFulfillmentType.selfPickup,
      'VENDOR_DELIVERY' => OrderFulfillmentType.vendorDelivery,
      'PARTNER_DELIVERY' => OrderFulfillmentType.partnerDelivery,
      _ => OrderFulfillmentType.vendorDelivery,
    };
  }

  static OrderPaymentMode _paymentMode(String? value) {
    return switch (value) {
      'RAZORPAY' => OrderPaymentMode.razorpay,
      'DIRECT_UPI' => OrderPaymentMode.directUpi,
      'COD' => OrderPaymentMode.cod,
      _ => OrderPaymentMode.directUpi,
    };
  }

  static OrderPaymentStatus _paymentStatus(String? value) {
    return switch (value) {
      'CAPTURED' => OrderPaymentStatus.captured,
      'CUSTOMER_MARKED_PAID' => OrderPaymentStatus.customerMarkedPaid,
      'VENDOR_CONFIRMED' ||
      'VENDOR_PAYMENT_CONFIRMED' => OrderPaymentStatus.vendorConfirmed,
      'REFUNDED' => OrderPaymentStatus.refunded,
      'DISPUTED' => OrderPaymentStatus.disputed,
      _ => OrderPaymentStatus.pending,
    };
  }
}
