import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../orders/data/orders_models.dart';

class PendingPlaceOrderState {
  const PendingPlaceOrderState({
    this.details = const {},
    this.failures = const {},
  });

  final Map<String, OrderDetail> details;
  final Map<String, String> failures;

  String? failureFor(String orderId) => failures[orderId];

  PendingPlaceOrderState copyWith({
    Map<String, OrderDetail>? details,
    Map<String, String>? failures,
  }) {
    return PendingPlaceOrderState(
      details: details ?? this.details,
      failures: failures ?? this.failures,
    );
  }
}

class PendingPlaceOrderNotifier extends Notifier<PendingPlaceOrderState> {
  @override
  PendingPlaceOrderState build() => const PendingPlaceOrderState();

  void stage(String pendingOrderId, OrderDetail detail) {
    final details = Map<String, OrderDetail>.from(state.details);
    final failures = Map<String, String>.from(state.failures)
      ..remove(pendingOrderId);
    details[pendingOrderId] = detail;
    state = state.copyWith(details: details, failures: failures);
  }

  void resolve(String pendingOrderId) {
    final details = Map<String, OrderDetail>.from(state.details)
      ..remove(pendingOrderId);
    final failures = Map<String, String>.from(state.failures)
      ..remove(pendingOrderId);
    state = state.copyWith(details: details, failures: failures);
  }

  void fail(String pendingOrderId, String message) {
    final failures = Map<String, String>.from(state.failures);
    failures[pendingOrderId] = message;
    state = state.copyWith(failures: failures);
  }
}

final pendingPlaceOrderProvider =
    NotifierProvider<PendingPlaceOrderNotifier, PendingPlaceOrderState>(
      PendingPlaceOrderNotifier.new,
    );
