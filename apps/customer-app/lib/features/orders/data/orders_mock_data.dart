import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'orders_models.dart';

abstract final class OrdersMockData {
  static final activeOrders = [
    ActiveOrder(
      id: 'order-ac',
      orderNumber: 'NZ48213',
      productName: 'O General 2 Ton Split AC',
      sellerName: 'Shiv Electronics',
      imageColor: Color(0xFFE2E8F0),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=400&q=80',
      currentStage: OrderStage.outForDelivery,
      createdAt: DateTime(2026, 8, 18, 10, 30),
      etaMinutes: 5,
      showDetailedTracking: true,
      trackingImageUrl:
          'https://images.unsplash.com/photo-1419242902214-272b3f66ee7a?w=800&q=80',
      driver: OrderDriver(
        name: 'Amit Kumar',
        vehicleInfo: 'Bike · MP04 AB 1234',
        photoUrl:
            'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80',
      ),
    ),
    ActiveOrder(
      id: 'order-groceries',
      orderNumber: 'NZ48219',
      productName: 'Weekly Groceries (6 items)',
      sellerName: 'Fresh Mart',
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
      currentStage: OrderStage.confirmed,
      createdAt: DateTime(2026, 8, 18, 8, 15),
      itemCount: 6,
      statusLabel: 'Confirmed',
    ),
  ];

  static const pastOrdersStats = PastOrdersStats(
    totalOrders: 14,
    totalSpent: 62340,
    totalSaved: 8120,
  );

  static final pastOrders = [
    PastOrder(
      id: 'past-shiv',
      storeName: 'Shiv Electronics',
      date: DateTime(2026, 6, 12),
      itemCount: 1,
      totalAmount: 47499,
      imageColor: const Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=400&q=80',
      rating: 4,
      status: PastOrderStatus.delivered,
    ),
    PastOrder(
      id: 'past-fresh',
      storeName: 'Fresh Mart',
      date: DateTime(2026, 6, 8),
      itemCount: 6,
      totalAmount: 2840,
      imageColor: const Color(0xFF059669),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
      status: PastOrderStatus.delivered,
    ),
    PastOrder(
      id: 'past-tailor',
      storeName: 'Maa Tailors',
      date: DateTime(2026, 6, 2),
      itemCount: 1,
      totalAmount: 650,
      imageColor: const Color(0xFF7C3AED),
      placeholderIcon: LucideIcons.scissors,
      imageUrl:
          'https://images.unsplash.com/photo-1558171813-4c088753af8f?w=400&q=80',
      isBooking: true,
      rating: 5,
      status: PastOrderStatus.delivered,
    ),
    PastOrder(
      id: 'past-spicy',
      storeName: 'Spicy Corner',
      date: DateTime(2026, 5, 28),
      itemCount: 2,
      totalAmount: 480,
      imageColor: const Color(0xFFDC2626),
      placeholderIcon: LucideIcons.utensils,
      imageUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?w=400&q=80',
      status: PastOrderStatus.cancelled,
    ),
  ];

  static OrderReviewInfo? reviewInfoFor(String orderId) {
    if (orderId == 'order-ac') {
      return const OrderReviewInfo(
        orderId: 'order-ac',
        productName: 'O General 2 Ton Split AC',
        sellerName: 'Shiv Electronics',
        deliveredLabel: 'Delivered 12 Jun',
        imageColor: Color(0xFFE2E8F0),
        placeholderIcon: LucideIcons.airVent,
        imageUrl:
            'https://images.unsplash.com/photo-1631545806609-01f817099c98?w=400&q=80',
      );
    }
    return null;
  }
}
