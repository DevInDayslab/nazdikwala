import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/wallet_local_store.dart';
import '../../cart/application/optimistic_order_from_cart.dart';
import '../../cart/application/pending_place_order_provider.dart';
import '../application/orders_repository_provider.dart';
import '../data/orders_local_store.dart';
import '../data/orders_mock_data.dart';
import '../data/orders_models.dart';

final ordersProvider = NotifierProvider<OrdersNotifier, OrdersState>(
  OrdersNotifier.new,
);

final pastOrdersProvider =
    NotifierProvider<PastOrdersNotifier, List<PastOrder>>(
      PastOrdersNotifier.new,
    );

final orderDetailProvider = FutureProvider.family<OrderDetail?, String>((
  ref,
  orderId,
) async {
  if (!AppConfig.useApi) {
    return OrdersMockData.detailFor(orderId);
  }
  if (!ref.watch(onboardingProvider).isAuthenticated) {
    throw Exception('Please sign in to view this order');
  }
  final pending = ref.watch(pendingPlaceOrderProvider).details[orderId];
  if (pending != null) {
    return pending;
  }
  return ref.read(ordersRepositoryProvider).getOrderDetail(orderId);
});

class OrdersState {
  const OrdersState({
    this.activeOrders = const [],
    this.reviews = const {},
    this.pendingReviewOrderId,
  });

  final List<ActiveOrder> activeOrders;
  final Map<String, OrderReview> reviews;
  final String? pendingReviewOrderId;

  bool isReviewed(String orderId) => reviews.containsKey(orderId);

  OrderReview? reviewFor(String orderId) => reviews[orderId];

  OrdersState copyWith({
    List<ActiveOrder>? activeOrders,
    Map<String, OrderReview>? reviews,
    String? pendingReviewOrderId,
    bool clearPendingReview = false,
  }) {
    return OrdersState(
      activeOrders: activeOrders ?? this.activeOrders,
      reviews: reviews ?? this.reviews,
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
          deliveredLabel:
              order.deliveredLabel ??
              (order.activityType == OrderActivityType.pickup
                  ? 'Picked up today'
                  : 'Delivered today'),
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
  Timer? _apiPollTimer;
  bool _foreground = true;
  bool _ordersScreenVisible = false;

  @override
  OrdersState build() {
    ref.onDispose(() {
      _deliveryTimer?.cancel();
      _apiPollTimer?.cancel();
    });
    ref.keepAlive();

    ref.listen<bool>(
      onboardingProvider.select((state) => state.isAuthenticated),
      (previous, next) {
        if (!AppConfig.useApi) return;
        if (next) {
          _applyCachedOrdersToState();
          unawaited(_loadFromApi());
          unawaited(_syncPastOrdersInBackground());
          _syncPolling();
          return;
        }
        _apiPollTimer?.cancel();
        _apiPollTimer = null;
        state = const OrdersState();
      },
    );

    if (AppConfig.useApi && ref.read(onboardingProvider).isAuthenticated) {
      final cached = _readCachedOrders();
      Future.microtask(() async {
        await _loadFromApi();
        await _syncPastOrdersInBackground();
      });
      return OrdersState(
        activeOrders: cached?.activeOrders ?? const [],
        reviews: cached?.reviews ?? const {},
      );
    }

    final initial = OrdersState(
      activeOrders: List<ActiveOrder>.from(OrdersMockData.activeOrders),
      reviews: {
        for (final order in OrdersMockData.pastOrders)
          if (order.rating != null)
            order.id: OrderReview(orderId: order.id, rating: order.rating!),
      },
    );
    _startDeliverySimulation();
    return initial;
  }

  Future<void> _loadFromApi() async {
    try {
      final previous = state.activeOrders;
      final active = await ref
          .read(ordersRepositoryProvider)
          .listActiveOrders();
      final staged = previous
          .where((order) => isPendingPlaceOrderId(order.id))
          .where((order) => !active.any((api) => api.id == order.id));
      final merged = [...staged, ...active];
      final pendingReviewOrderId = newlyDeliveredOrderId(
        previous: previous,
        next: merged,
        reviewedOrderIds: state.reviews.keys.toSet(),
      );
      state = state.copyWith(
        activeOrders: merged,
        pendingReviewOrderId: pendingReviewOrderId,
      );
      unawaited(_persistActiveOrders(merged));
    } on Object {
      // Keep cached orders when the API is unavailable.
    }
    _syncPolling();
  }

  Future<void> refresh() => _loadFromApi();

  void stageActiveOrder(ActiveOrder order) {
    final rest = state.activeOrders.where(
      (existing) => existing.id != order.id,
    );
    final next = [order, ...rest];
    state = state.copyWith(activeOrders: next);
    unawaited(_persistActiveOrders(next));
    _syncPolling();
  }

  void replaceStagedOrderId(String fromId, String toId) {
    if (fromId == toId) return;
    final next = state.activeOrders.map((order) {
      if (order.id != fromId) return order;
      return order.copyWith(id: toId);
    }).toList();
    state = state.copyWith(activeOrders: next);
    unawaited(_persistActiveOrders(next));
  }

  void removeStagedOrder(String orderId) {
    final next = state.activeOrders
        .where((order) => order.id != orderId)
        .toList();
    if (next.length == state.activeOrders.length) return;
    state = state.copyWith(activeOrders: next);
    unawaited(_persistActiveOrders(next));
    _syncPolling();
  }

  void setForegroundPolling(bool foreground) {
    _foreground = foreground;
    if (foreground &&
        AppConfig.useApi &&
        ref.read(onboardingProvider).isAuthenticated) {
      unawaited(_loadFromApi());
      unawaited(_syncPastOrdersInBackground());
    }
    _syncPolling();
  }

  void setOrdersScreenVisible(bool visible) {
    _ordersScreenVisible = visible;
    if (visible &&
        AppConfig.useApi &&
        ref.read(onboardingProvider).isAuthenticated) {
      unawaited(ref.read(pastOrdersProvider.notifier).refresh());
    }
    _syncPolling();
  }

  void _syncPolling() {
    if (!AppConfig.useApi) return;
    final shouldPoll =
        _foreground && (_ordersScreenVisible || state.activeOrders.isNotEmpty);
    if (shouldPoll) {
      _startApiPolling();
    } else {
      _apiPollTimer?.cancel();
      _apiPollTimer = null;
    }
  }

  void _startApiPolling() {
    if (_apiPollTimer != null) return;
    _apiPollTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (ref.read(apiAvailabilityProvider).isUnreachable) return;
      _loadFromApi();
    });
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

      return order.copyWith(
        currentStage: nextStage,
        clearEta: delivered,
        statusLabel: delivered
            ? (order.activityType == OrderActivityType.pickup
                  ? 'Picked up'
                  : 'Delivered')
            : order.statusLabel,
        clearDriver: delivered,
        deliveredLabel: delivered
            ? _fulfilledLabel(order.activityType)
            : order.deliveredLabel,
      );
    }).toList();

    if (newlyDeliveredId == null) {
      return;
    }

    final orderId = newlyDeliveredId!;
    if (state.isReviewed(orderId)) {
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

  String _fulfilledLabel(OrderActivityType activityType) {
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
    final prefix = activityType == OrderActivityType.pickup
        ? 'Picked up'
        : 'Delivered';
    return '$prefix ${now.day} ${months[now.month - 1]}';
  }

  void markOrderDelivered(String orderId) {
    final updated = state.activeOrders.map((order) {
      if (order.id != orderId) {
        return order;
      }
      return order.copyWith(
        currentStage: OrderStage.delivered,
        statusLabel: order.activityType == OrderActivityType.pickup
            ? 'Picked up'
            : 'Delivered',
        clearEta: true,
        clearDriver: true,
        deliveredLabel: _fulfilledLabel(order.activityType),
      );
    }).toList();

    final alreadyReviewed = state.isReviewed(orderId);

    state = state.copyWith(
      activeOrders: updated,
      pendingReviewOrderId: alreadyReviewed ? null : orderId,
    );
  }

  void clearPendingReview() {
    state = state.copyWith(clearPendingReview: true);
  }

  Future<void> submitReview(
    String orderId, {
    required int rating,
    String comment = '',
  }) async {
    final trimmed = comment.trim();
    final ratingValue = rating.clamp(1, 5);

    final previousReview = state.reviews[orderId];
    final restorePendingOnFailure = state.pendingReviewOrderId == orderId;

    final next = Map<String, OrderReview>.from(state.reviews);
    next[orderId] = OrderReview(
      orderId: orderId,
      rating: ratingValue,
      comment: trimmed.isEmpty ? null : trimmed,
    );
    state = state.copyWith(reviews: next, clearPendingReview: true);
    unawaited(_persistReviews(next));

    if (AppConfig.useApi && ref.read(onboardingProvider).isAuthenticated) {
      unawaited(
        _syncReviewToBackend(
          orderId: orderId,
          rating: ratingValue,
          comment: trimmed.isEmpty ? null : trimmed,
          previousReview: previousReview,
          restorePendingOnFailure: restorePendingOnFailure,
        ),
      );
    }
  }

  Future<void> _syncReviewToBackend({
    required String orderId,
    required int rating,
    required String? comment,
    required OrderReview? previousReview,
    required bool restorePendingOnFailure,
  }) async {
    try {
      await ref
          .read(ordersRepositoryProvider)
          .submitReview(orderId: orderId, rating: rating, comment: comment);
    } on Object {
      final rolled = Map<String, OrderReview>.from(state.reviews);
      if (previousReview != null) {
        rolled[orderId] = previousReview;
      } else {
        rolled.remove(orderId);
      }
      state = state.copyWith(
        reviews: rolled,
        pendingReviewOrderId: restorePendingOnFailure
            ? orderId
            : state.pendingReviewOrderId,
        clearPendingReview: !restorePendingOnFailure,
      );
      unawaited(_persistReviews(rolled));
    }
  }

  CachedCustomerOrders? _readCachedOrders() {
    try {
      final store = ref.read(ordersLocalStoreProvider);
      final sessionCache = store.loadForActiveSession();
      if (sessionCache != null) return sessionCache;
      final userId = _sessionUserId();
      if (userId.isEmpty) return null;
      return store.loadForUser(userId);
    } catch (_) {
      return null;
    }
  }

  void _applyCachedOrdersToState() {
    final cached = _readCachedOrders();
    if (cached == null) return;
    state = OrdersState(
      activeOrders: cached.activeOrders,
      reviews: cached.reviews,
    );
  }

  Future<void> _syncPastOrdersInBackground() async {
    if (!AppConfig.useApi || !ref.read(onboardingProvider).isAuthenticated) {
      return;
    }
    try {
      await ref.read(pastOrdersProvider.notifier).refresh();
    } on Object {
      // Keep cached past orders when the API is unavailable.
    }
  }

  String _sessionUserId() {
    final profileId = ref.read(profileProvider).userId;
    if (profileId.isNotEmpty) {
      return profileId;
    }
    try {
      return ref.read(walletLocalStoreProvider).sessionUserId ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _persistActiveOrders(List<ActiveOrder> active) async {
    final userId = _sessionUserId();
    if (userId.isEmpty) return;
    try {
      await ref
          .read(ordersLocalStoreProvider)
          .saveSnapshot(
            userId: userId,
            activeOrders: active,
            reviews: state.reviews,
          );
    } catch (_) {}
  }

  Future<void> _persistReviews(Map<String, OrderReview> reviews) async {
    final userId = _sessionUserId();
    if (userId.isEmpty) return;
    try {
      await ref
          .read(ordersLocalStoreProvider)
          .saveSnapshot(userId: userId, reviews: reviews);
    } catch (_) {}
  }
}

class PastOrdersNotifier extends Notifier<List<PastOrder>> {
  @override
  List<PastOrder> build() {
    if (!AppConfig.useApi || !ref.read(onboardingProvider).isAuthenticated) {
      return OrdersMockData.pastOrders;
    }
    final cached = _readCachedOrders()?.pastOrders;
    Future.microtask(_loadFromApi);
    return cached ?? const [];
  }

  Future<void> refresh() => _loadFromApi();

  Future<void> _loadFromApi() async {
    try {
      final past = await ref.read(ordersRepositoryProvider).listPastOrders();
      state = past;
      unawaited(_persistPastOrders(past));
    } on Object {
      // Keep cached past orders when the API is unavailable.
    }
  }

  CachedCustomerOrders? _readCachedOrders() {
    try {
      final store = ref.read(ordersLocalStoreProvider);
      final sessionCache = store.loadForActiveSession();
      if (sessionCache != null) return sessionCache;
      final profileId = ref.read(profileProvider).userId;
      if (profileId.isEmpty) return null;
      return store.loadForUser(profileId);
    } catch (_) {
      return null;
    }
  }

  String _sessionUserId() {
    final profileId = ref.read(profileProvider).userId;
    if (profileId.isNotEmpty) {
      return profileId;
    }
    try {
      return ref.read(walletLocalStoreProvider).sessionUserId ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> _persistPastOrders(List<PastOrder> past) async {
    final userId = _sessionUserId();
    if (userId.isEmpty) return;
    try {
      await ref
          .read(ordersLocalStoreProvider)
          .saveSnapshot(userId: userId, pastOrders: past);
    } catch (_) {}
  }
}

String? newlyDeliveredOrderId({
  required List<ActiveOrder> previous,
  required List<ActiveOrder> next,
  required Set<String> reviewedOrderIds,
}) {
  if (previous.isEmpty) return null;
  final previousById = {
    for (final order in previous) order.id: order.currentStage,
  };
  for (final order in next) {
    final previousStage = previousById[order.id];
    if (previousStage == null || previousStage == OrderStage.delivered) {
      continue;
    }
    if (order.currentStage != OrderStage.delivered) continue;
    if (reviewedOrderIds.contains(order.id)) continue;
    return order.id;
  }
  return null;
}
