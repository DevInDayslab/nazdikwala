import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/orders_repository_provider.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';

final ordersProvider = NotifierProvider<OrdersNotifier, OrdersState>(
  OrdersNotifier.new,
);

final pastOrdersProvider = FutureProvider<List<PastOrder>>((ref) async {
  if (!AppConfig.useApi || !ref.watch(onboardingProvider).isAuthenticated) {
    return OrdersMockData.pastOrders;
  }
  return ref.watch(ordersRepositoryProvider).listPastOrders();
});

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

  ActiveOrder? activeOrderById(String orderId) {
    for (final order in activeOrders) {
      if (order.id == orderId) {
        return order;
      }
    }
    return null;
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
}

class OrdersNotifier extends Notifier<OrdersState> {
  Timer? _deliveryTimer;

  @override
  OrdersState build() {
    ref.onDispose(() => _deliveryTimer?.cancel());
    ref.keepAlive();

    if (AppConfig.useApi && ref.read(onboardingProvider).isAuthenticated) {
      Future.microtask(_loadFromApi);
      return const OrdersState();
    }

    final initial = OrdersState(
      activeOrders: List<ActiveOrder>.from(OrdersMockData.activeOrders),
    );
    _startDeliverySimulation();
    return initial;
  }

  Future<void> _loadFromApi() async {
    try {
      final active =
          await ref.read(ordersRepositoryProvider).listActiveOrders();
      state = state.copyWith(activeOrders: active);
    } on Object {
      // Keep empty state when orders API is unavailable.
    }
  }

  Future<void> refresh() => _loadFromApi();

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

      return order.copyWith(
        currentStage: nextStage,
        clearEta: delivered,
        statusLabel: delivered ? 'Delivered' : order.statusLabel,
        clearDriver: delivered,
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
      return order.copyWith(
        currentStage: OrderStage.delivered,
        statusLabel: 'Delivered',
        clearEta: true,
        clearDriver: true,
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
