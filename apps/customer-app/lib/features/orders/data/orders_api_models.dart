import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/orders_models.dart';

class OrdersApiMapper {
  static ActiveOrder toActiveOrder(Map<String, dynamic> json) {
    final vendorId = json['vendorId'] as String? ?? '';
    final status = json['orderStatus'] as String? ?? 'INITIATED';
    final paymentStatus = json['paymentStatus'] as String?;
    final statusLabel = status == 'CONFIRMED' &&
            (paymentStatus == 'CUSTOMER_MARKED_PAID' ||
                paymentStatus == 'PENDING')
        ? paymentStatusLabel(paymentStatus)
        : _statusLabel(status);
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
      statusLabel: statusLabel,
      showDetailedTracking: _isTrackable(status),
    );
  }

  static PastOrder toPastOrder(Map<String, dynamic> json) {
    final vendorId = json['vendorId'] as String? ?? '';
    final status = json['orderStatus'] as String? ?? 'COMPLETED';
    final createdAt = DateTime.tryParse(json['createdAt'] as String? ?? '') ??
        DateTime.now();
    return PastOrder(
      id: json['id'] as String,
      storeName: json['vendorName'] as String? ?? 'Shop',
      date: createdAt,
      itemCount: 1,
      totalAmount: _minorToRupee(json['totalAmountMinor']),
      imageColor: _colorFor(vendorId),
      placeholderIcon: LucideIcons.package,
      status: _pastStatus(status),
      activityType: _activityType(json['fulfillmentType'] as String?),
      locality: 'Near you',
    );
  }

  static OrderStage _stageFor(String status) {
    return switch (status) {
      'INITIATED' || 'PENDING_VENDOR_ACCEPTANCE' => OrderStage.initiated,
      'CONFIRMED' => OrderStage.confirmed,
      'PACKING' => OrderStage.packing,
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

  static String _statusLabel(String status) {
    return switch (status) {
      'PENDING_VENDOR_ACCEPTANCE' => 'Waiting for shop',
      'CONFIRMED' => 'Confirmed',
      'PACKING' => 'Packing your order',
      'OUT_FOR_DELIVERY' => 'Out for delivery',
      'DELIVERED' => 'Delivered',
      'DISPUTED' => 'Payment disputed',
      _ => 'Order update',
    };
  }

  static String paymentStatusLabel(String? paymentStatus) {
    return switch (paymentStatus) {
      'CUSTOMER_MARKED_PAID' => 'Waiting for shop payment confirmation',
      'VENDOR_PAYMENT_CONFIRMED' || 'VENDOR_CONFIRMED' => 'Payment confirmed',
      'DISPUTED' => 'Payment disputed',
      'PENDING' => 'Pay via UPI',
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
}
