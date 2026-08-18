import 'package:flutter/material.dart';

enum OrderStage {
  initiated,
  confirmed,
  packing,
  outForDelivery,
  delivered,
}

enum PastOrderFilter { all, thisMonth, delivered, cancelled }

enum OrdersFilter { all, inProgress, delivered, cancelled }

enum PastOrderStatus { delivered, cancelled }

class OrderDriver {
  const OrderDriver({
    required this.name,
    required this.vehicleInfo,
    this.photoUrl,
  });

  final String name;
  final String vehicleInfo;
  final String? photoUrl;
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
    required this.createdAt,
    this.imageUrl,
    this.itemCount,
    this.etaMinutes,
    this.statusLabel,
    this.driver,
    this.trackingImageUrl,
    this.showDetailedTracking = false,
    this.deliveredLabel,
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
  final DateTime createdAt;
  final int? etaMinutes;
  final String? statusLabel;
  final OrderDriver? driver;
  final String? trackingImageUrl;
  final bool showDetailedTracking;
  final String? deliveredLabel;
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
    this.imageUrl,
    this.isBooking = false,
    this.rating,
  });

  final String id;
  final String storeName;
  final DateTime date;
  final int itemCount;
  final int totalAmount;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final bool isBooking;
  final int? rating;
  final PastOrderStatus status;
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
