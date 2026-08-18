import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';

final ordersProvider = NotifierProvider<OrdersNotifier, OrdersState>(
  OrdersNotifier.new,
);

class OrdersState {
  const OrdersState({
    this.activeOrders = const [],
    this.reviewedOrderIds = const {},
    this.pendingReviewOrderId,
  });

  final List<ActiveOrder> activeOrders;
  final Set<String> reviewedOrderIds;
  final String? pendingReviewOrderId;

  OrdersState copyWith({
    List<ActiveOrder>? activeOrders,
    Set<String>? reviewedOrderIds,
    String? pendingReviewOrderId,
    bool clearPendingReview = false,
  }) {
    return OrdersState(
      activeOrders: activeOrders ?? this.activeOrders,
      reviewedOrderIds: reviewedOrderIds ?? this.reviewedOrderIds,
      pendingReviewOrderId: clearPendingReview
          ? null
          : pendingReviewOrderId ?? this.pendingReviewOrderId,
    );
  }

  OrderReviewInfo? reviewInfoFor(String orderId) {
    for (final order in activeOrders) {
      if (order.id == orderId) {
        return OrderReviewInfo(
          orderId: order.id,
          productName: order.productName,
          sellerName: order.sellerName,
          deliveredLabel: order.deliveredLabel ?? 'Delivered today',
          imageColor: order.imageColor,
          placeholderIcon: order.placeholderIcon,
          imageUrl: order.imageUrl,
        );
      }
    }
    return OrdersMockData.reviewInfoFor(orderId);
  }

  ActiveOrder? activeOrderById(String orderId) {
    for (final order in activeOrders) {
      if (order.id == orderId) {
        return order;
      }
    }
    return null;
  }
}

class OrdersNotifier extends Notifier<OrdersState> {
  Timer? _deliveryTimer;

  @override
  OrdersState build() {
    ref.onDispose(() => _deliveryTimer?.cancel());
    ref.keepAlive();

    final initial = OrdersState(
      activeOrders: List<ActiveOrder>.from(OrdersMockData.activeOrders),
    );
    _startDeliverySimulation();
    return initial;
  }

  void _startDeliverySimulation() {
    _deliveryTimer?.cancel();
    _deliveryTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      _advanceTrackableOrders();
    });
  }

  void _advanceTrackableOrders() {
    String? newlyDeliveredId;
    final updated = state.activeOrders.map((order) {
      if (!order.showDetailedTracking ||
          order.currentStage == OrderStage.delivered) {
        return order;
      }

      final nextStage = _nextStage(order.currentStage);
      final delivered = nextStage == OrderStage.delivered;
      if (delivered) {
        newlyDeliveredId = order.id;
      }

      return ActiveOrder(
        id: order.id,
        orderNumber: order.orderNumber,
        productName: order.productName,
        sellerName: order.sellerName,
        imageColor: order.imageColor,
        placeholderIcon: order.placeholderIcon,
        imageUrl: order.imageUrl,
        itemCount: order.itemCount,
        currentStage: nextStage,
        createdAt: order.createdAt,
        etaMinutes: delivered ? null : order.etaMinutes,
        statusLabel: delivered ? 'Delivered' : order.statusLabel,
        driver: delivered ? null : order.driver,
        trackingImageUrl: order.trackingImageUrl,
        showDetailedTracking: order.showDetailedTracking,
        deliveredLabel: delivered ? _deliveredLabel() : order.deliveredLabel,
      );
    }).toList();

    if (newlyDeliveredId == null) {
      return;
    }

    final orderId = newlyDeliveredId!;
    if (state.reviewedOrderIds.contains(orderId)) {
      state = state.copyWith(activeOrders: updated);
      return;
    }

    state = state.copyWith(
      activeOrders: updated,
      pendingReviewOrderId: orderId,
    );
  }

  OrderStage _nextStage(OrderStage stage) {
    return switch (stage) {
      OrderStage.initiated => OrderStage.confirmed,
      OrderStage.confirmed => OrderStage.packing,
      OrderStage.packing => OrderStage.outForDelivery,
      OrderStage.outForDelivery => OrderStage.delivered,
      OrderStage.delivered => OrderStage.delivered,
    };
  }

  String _deliveredLabel() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = DateTime.now();
    return 'Delivered ${now.day} ${months[now.month - 1]}';
  }

  void markOrderDelivered(String orderId) {
    final updated = state.activeOrders.map((order) {
      if (order.id != orderId) {
        return order;
      }
      return ActiveOrder(
        id: order.id,
        orderNumber: order.orderNumber,
        productName: order.productName,
        sellerName: order.sellerName,
        imageColor: order.imageColor,
        placeholderIcon: order.placeholderIcon,
        imageUrl: order.imageUrl,
        itemCount: order.itemCount,
        currentStage: OrderStage.delivered,
        createdAt: order.createdAt,
        statusLabel: 'Delivered',
        trackingImageUrl: order.trackingImageUrl,
        showDetailedTracking: order.showDetailedTracking,
        deliveredLabel: _deliveredLabel(),
      );
    }).toList();

    final alreadyReviewed = state.reviewedOrderIds.contains(orderId);

    state = state.copyWith(
      activeOrders: updated,
      pendingReviewOrderId: alreadyReviewed ? null : orderId,
    );
  }

  void clearPendingReview() {
    state = state.copyWith(clearPendingReview: true);
  }

  void submitReview(String orderId) {
    state = state.copyWith(
      reviewedOrderIds: {...state.reviewedOrderIds, orderId},
      clearPendingReview: true,
    );
  }
}
