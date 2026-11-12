import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_connectivity_recovery.dart';
import 'vendor_order_optimistic.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../dashboard/application/dashboard_provider.dart';
import 'delivery_contacts_provider.dart';
import '../data/orders_repository_impl.dart';
import '../domain/order_details.dart';
import '../domain/payment_claim.dart';
import '../domain/new_order_request.dart';
import '../domain/vendor_order.dart';
import '../domain/vendor_order_api.dart';
import 'vendor_order_sync.dart';

export 'vendor_order_sync.dart';

final ordersRepositoryProvider = Provider<OrdersRepositoryImpl>(
  (ref) => OrdersRepositoryImpl(ref.watch(apiClientProvider)),
);

class OrdersNotifier extends AsyncNotifier<VendorOrdersState> {
  Future<void>? _inFlightRefresh;

  @override
  Future<VendorOrdersState> build() async {
    if (!AppConfig.useApi) {
      return const VendorOrdersState(
        pending: VendorOrderPreviewData.pending,
        active: VendorOrderPreviewData.active,
        completed: VendorOrderPreviewData.completed,
      );
    }
    return _loadAll();
  }

  Future<VendorOrdersState> _loadAll() async {
    final repository = ref.read(ordersRepositoryProvider);
    final results = await Future.wait([
      repository.listOrders(status: 'pending'),
      repository.listOrders(status: 'active'),
      repository.listOrders(status: 'completed'),
    ]);
    return VendorOrdersState(
      pending: results[0].map((order) => order.toVendorOrder()).toList(),
      active: results[1].map((order) => order.toVendorOrder()).toList(),
      completed: results[2].map((order) => order.toVendorOrder()).toList(),
    );
  }

  Future<void> refresh() async {
    if (_inFlightRefresh != null) {
      await _inFlightRefresh;
      return;
    }
    final pending = _doRefresh();
    _inFlightRefresh = pending;
    try {
      await pending;
    } finally {
      if (identical(_inFlightRefresh, pending)) {
        _inFlightRefresh = null;
      }
    }
  }

  Future<void> _doRefresh() async {
    final previous = state;
    if (previous is AsyncData<VendorOrdersState>) {
      state = AsyncLoading<VendorOrdersState>().copyWithPrevious(previous);
    } else if (previous is AsyncError) {
      state = const AsyncLoading<VendorOrdersState>();
    }
    state = await AsyncValue.guard(() async {
      if (!AppConfig.useApi) {
        return const VendorOrdersState(
          pending: VendorOrderPreviewData.pending,
          active: VendorOrderPreviewData.active,
          completed: VendorOrderPreviewData.completed,
        );
      }
      await ensureApiReachable(ref);
      return _loadAll();
    });
  }

  void _applyDetail(VendorOrderApiDetail detail) {
    final current = state.asData?.value ?? const VendorOrdersState();
    final next = applyVendorOrderToState(current, detail);
    state = AsyncData(next);
    ref.read(dashboardProvider.notifier).applyFromOrders(
          next,
          changed: detail,
        );
  }

  VendorOrderApiDetail _detailForMutation(VendorOrder order, String orderId) {
    final cached = state.asData?.value.orderDetailsById[orderId];
    if (cached != null) return cached;
    return fallbackDetailFromOrder(
      order,
      orderId,
      orderStatus: order.orderStatus ?? 'PENDING_VENDOR_ACCEPTANCE',
      paymentStatus: order.paymentStatus,
    );
  }

  Future<VendorOrderApiDetail> _syncOrderMutation({
    required VendorOrderApiDetail optimistic,
    required Future<VendorOrderApiDetail> Function() remote,
  }) async {
    final prior = state.asData?.value;
    _applyDetail(optimistic);
    try {
      final detail = await remote();
      _applyDetail(detail);
      return detail;
    } on Object {
      if (prior != null) {
        state = AsyncData(prior);
        ref.read(dashboardProvider.notifier).applyFromOrders(prior);
      }
      rethrow;
    }
  }

  Future<VendorOrderApiDetail?> syncRemoteOrder(String orderId) async {
    if (orderId.isEmpty) return null;
    try {
      final detail = await loadOrderDetail(orderId);
      return detail;
    } on Object {
      return null;
    }
  }

  VendorOrderApiDetail? peekOrderDetail(String orderId) {
    return state.asData?.value.orderDetailsById[orderId];
  }

  Future<VendorOrderApiDetail> loadOrderDetail(String orderId) async {
    if (!AppConfig.useApi || orderId.startsWith('preview-')) {
      final detail = _previewDetailFor(orderId);
      _applyDetail(detail);
      return detail;
    }

    final detail = await ref.read(ordersRepositoryProvider).getOrder(orderId);
    _applyDetail(detail);
    return detail;
  }

  VendorOrder? findOrderById(String orderId) {
    final ordersState = state.asData?.value;
    if (ordersState == null) return null;
    for (final order in [
      ...ordersState.pending,
      ...ordersState.active,
      ...ordersState.completed,
    ]) {
      if (order.id?.trim() == orderId) return order;
    }
    return null;
  }

  VendorOrder? findOrderByNumber(String orderNumber) {
    final normalized = orderNumber.startsWith('#')
        ? orderNumber
        : '#$orderNumber';
    final ordersState = state.asData?.value;
    if (ordersState == null) return null;
    final all = [
      ...ordersState.pending,
      ...ordersState.active,
      ...ordersState.completed,
    ];
    for (final order in all) {
      if (order.orderNumber == normalized) return order;
    }
    return null;
  }

  String? _orderIdForNumber(String orderNumber) {
    final details = state.asData?.value.orderDetailsById;
    if (details == null) return null;
    for (final entry in details.entries) {
      final summary = entry.value.summary;
      if (summary.orderNumber == orderNumber ||
          '#${summary.orderNumber}' == orderNumber) {
        return entry.key;
      }
    }
    return null;
  }

  Future<VendorOrderApiDetail> acceptOrder(
    VendorOrder order, {
    int? deliveryFeeMinor,
  }) async {
    final orderId = await _resolveOrderId(order);
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null || !AppConfig.useApi || orderId.startsWith('preview-')) {
      final detail = _previewDetailFor(
        orderId,
        afterAccept: true,
      );
      _applyDetail(detail);
      return detail;
    }

    final base = _detailForMutation(order, orderId);
    final optimistic = optimisticAcceptedDetail(
      base,
      deliveryFeeMinor: deliveryFeeMinor,
    );
    final repository = ref.read(ordersRepositoryProvider);
    return _syncOrderMutation(
      optimistic: optimistic,
      remote: () => repository.acceptOrder(
        vendorId,
        orderId,
        deliveryFeeMinor: deliveryFeeMinor,
      ),
    );
  }

  Future<void> rejectOrder(VendorOrder order, {String? reason}) async {
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null || !AppConfig.useApi) return;
    final orderId = await _resolveOrderId(order);
    final base = _detailForMutation(order, orderId);
    final optimistic = optimisticRejectedDetail(base);
    final repository = ref.read(ordersRepositoryProvider);
    await _syncOrderMutation(
      optimistic: optimistic,
      remote: () =>
          repository.rejectOrder(vendorId, orderId, reason: reason),
    );
  }

  Future<OrderDetails> confirmPaymentForOrder(
    String orderId, {
    required bool received,
  }) async {
    if (!AppConfig.useApi) {
      final detail = _previewDetailFor(
        orderId,
        afterAccept: true,
        paymentStatus: received ? 'VENDOR_PAYMENT_CONFIRMED' : 'DISPUTED',
      );
      _applyDetail(detail);
      return detail.toOrderDetails();
    }
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null) {
      throw StateError('Vendor profile is required to confirm payment');
    }
    final cached = state.asData?.value.orderDetailsById[orderId];
    final listOrder = findOrderById(orderId);
    final base = cached ??
        fallbackDetailFromOrder(
          listOrder ??
              VendorOrder(
                id: orderId,
                orderNumber: orderId,
                customerName: 'Customer',
                itemCount: 1,
                totalLabel: '₹0',
                status: VendorListOrderStatus.preparing,
                deliveryType: VendorOrderDeliveryType.delivery,
              ),
          orderId,
          orderStatus: listOrder?.orderStatus ?? 'CONFIRMED',
          paymentStatus: listOrder?.paymentStatus,
        );
    final optimistic = optimisticPaymentConfirmationDetail(
      base,
      received: received,
    );
    final repository = ref.read(ordersRepositoryProvider);
    final detail = await _syncOrderMutation(
      optimistic: optimistic,
      remote: () async {
        await repository.confirmPayment(
          orderId,
          received: received,
          vendorId: vendorId,
        );
        return repository.getOrder(orderId);
      },
    );
    return detail.toOrderDetails();
  }

  Future<VendorOrderApiDetail> updateOrderStatus(
    VendorOrder order,
    String toStatus,
  ) async {
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null || !AppConfig.useApi) {
      throw StateError('Vendor profile is required to update orders');
    }
    final orderId = await _resolveOrderId(order);
    final base = _detailForMutation(order, orderId);
    final optimistic = optimisticOrderStatusDetail(base, toStatus);
    final repository = ref.read(ordersRepositoryProvider);
    return _syncOrderMutation(
      optimistic: optimistic,
      remote: () =>
          repository.updateOrderStatus(vendorId, orderId, toStatus),
    );
  }

  Future<VendorOrderApiDetail> updateRider(
    VendorOrder order, {
    required String riderName,
    required String riderPhone,
  }) async {
    if (!AppConfig.useApi) {
      throw StateError('API is disabled');
    }
    final orderId = await _resolveOrderId(order);
    final base = _detailForMutation(order, orderId);
    final optimistic = patchVendorOrderDetail(
      base,
      riderName: riderName,
      riderPhone: riderPhone,
    );
    final repository = ref.read(ordersRepositoryProvider);
    final detail = await _syncOrderMutation(
      optimistic: optimistic,
      remote: () => repository.updateRider(
        orderId,
        riderName: riderName,
        riderPhone: riderPhone,
      ),
    );
    ref.invalidate(deliveryContactsProvider);
    return detail;
  }

  Future<OrderDetails> assignPlatformDelivery(String orderId) async {
    final cached = state.asData?.value.orderDetailsById[orderId];
    final repository = ref.read(ordersRepositoryProvider);
    if (cached == null) {
      final detail = await repository.assignPlatformDelivery(orderId);
      _applyDetail(detail);
      return detail.toOrderDetails();
    }
    final optimistic = patchVendorOrderDetail(
      cached,
      platformDeliveryStatus: 'REQUESTED',
    );
    final detail = await _syncOrderMutation(
      optimistic: optimistic,
      remote: () => repository.assignPlatformDelivery(orderId),
    );
    return detail.toOrderDetails();
  }

  Future<OrderDetails> confirmDirectUpiRefund(String orderId) async {
    final cached = state.asData?.value.orderDetailsById[orderId];
    if (cached != null) {
      final optimistic = patchVendorOrderDetail(
        cached,
        clearPendingRefund: true,
      );
      final repository = ref.read(ordersRepositoryProvider);
      final detail = await _syncOrderMutation(
        optimistic: optimistic,
        remote: () async {
          await repository.confirmDirectUpiRefund(orderId);
          return repository.getOrder(orderId);
        },
      );
      return detail.toOrderDetails();
    }
    await ref.read(ordersRepositoryProvider).confirmDirectUpiRefund(orderId);
    return (await loadOrderDetail(orderId)).toOrderDetails();
  }

  Future<String> _resolveOrderId(VendorOrder order) async {
    final orderId = order.id?.trim();
    if (orderId != null && orderId.isNotEmpty) {
      return orderId;
    }

    final previewId = 'preview-${order.orderNumber.replaceAll('#', '')}';
    if (!AppConfig.useApi) {
      return previewId;
    }

    final cached = _orderIdForNumber(order.orderNumber);
    if (cached != null) return cached;

    final ordersState = state.asData?.value;
    if (ordersState != null) {
      for (final listOrder in [
        ...ordersState.pending,
        ...ordersState.active,
        ...ordersState.completed,
      ]) {
        if (_orderNumbersMatch(listOrder.orderNumber, order.orderNumber)) {
          final listOrderId = listOrder.id?.trim();
          if (listOrderId != null && listOrderId.isNotEmpty) {
            return listOrderId;
          }
        }
      }
    }

    final repository = ref.read(ordersRepositoryProvider);
    for (final status in ['pending', 'active', 'completed']) {
      try {
        final orders = await repository.listOrders(status: status);
        final match = orders.where(
          (entry) => _orderNumbersMatch(entry.orderNumber, order.orderNumber),
        );
        if (match.isNotEmpty) {
          return match.first.id;
        }
      } catch (_) {
        continue;
      }
    }

    throw StateError('Could not resolve order id for ${order.orderNumber}');
  }

  bool _orderNumbersMatch(String left, String right) {
    String normalize(String value) {
      final trimmed = value.trim();
      return trimmed.startsWith('#') ? trimmed : '#$trimmed';
    }

    return normalize(left) == normalize(right);
  }

  Future<String> resolveOrderId(VendorOrder order) => _resolveOrderId(order);

  Future<NewOrderRequest> newOrderRequestFor(VendorOrder order) async {
    final orderId = await _resolveOrderId(order);
    final detail = await loadOrderDetail(orderId);
    return detail.toNewOrderRequest();
  }

  Future<OrderDetails> orderDetailsFor(VendorOrder order) async {
    final orderId = await _resolveOrderId(order);
    final detail = await loadOrderDetail(orderId);
    return detail.toOrderDetails();
  }

  Future<PaymentClaim> paymentClaimFor(VendorOrder order) async {
    final orderId = await _resolveOrderId(order);
    final detail = await loadOrderDetail(orderId);
    return detail.toPaymentClaim();
  }
}

final ordersProvider =
    AsyncNotifierProvider<OrdersNotifier, VendorOrdersState>(
  OrdersNotifier.new,
);

VendorOrderApiDetail _previewDetailFor(
  String orderId, {
  bool afterAccept = false,
  String? paymentStatus,
}) {
  final orderNumber = orderId.replaceFirst('preview-', '#');
  final normalized = orderNumber.startsWith('#') ? orderNumber : '#$orderNumber';

  VendorOrder? listOrder;
  for (final order in [
    ...VendorOrderPreviewData.pending,
    ...VendorOrderPreviewData.active,
    ...VendorOrderPreviewData.completed,
  ]) {
    if (order.orderNumber == normalized) {
      listOrder = order;
      break;
    }
  }

  final customerName = listOrder?.customerName ?? 'Customer';
  final totalMinor = _minorFromLabel(listOrder?.totalLabel ?? '₹450');
  final status = switch (listOrder?.status) {
    VendorListOrderStatus.pending =>
      afterAccept ? 'CONFIRMED' : 'PENDING_VENDOR_ACCEPTANCE',
    VendorListOrderStatus.preparing => 'PACKING',
    VendorListOrderStatus.outForDelivery => 'OUT_FOR_DELIVERY',
    VendorListOrderStatus.delivered => 'DELIVERED',
    VendorListOrderStatus.notAccepted => 'EXPIRED',
    VendorListOrderStatus.cancelled => 'CANCELLED',
    VendorListOrderStatus.rejected => 'REJECTED',
    null => afterAccept ? 'CONFIRMED' : 'PENDING_VENDOR_ACCEPTANCE',
  };
  final resolvedPaymentStatus = paymentStatus ??
      (afterAccept ? 'PENDING' : 'PENDING');
  final actions = resolvedPaymentStatus == 'CUSTOMER_MARKED_PAID'
      ? const ['vendor_confirm_payment', 'view_order']
      : afterAccept
          ? const ['view_upi_instructions', 'view_order']
          : const ['view_order'];

  return VendorOrderApiDetail(
    summary: VendorOrderApiSummary(
      id: orderId,
      orderNumber: normalized,
      orderStatus: status,
      fulfillmentType: listOrder?.deliveryType == VendorOrderDeliveryType.pickup
          ? 'SELF_PICKUP'
          : 'VENDOR_DELIVERY',
      totalAmountMinor: totalMinor,
      customerName: customerName,
      customerPhone: '+919812344556',
      itemCount: listOrder?.itemCount ?? 2,
      itemSummaries: listOrder?.itemSummaries ?? const [],
      distanceLabel: listOrder?.distanceLabel ?? '1.0 km',
      paymentMode: 'DIRECT_UPI',
      paymentStatus: resolvedPaymentStatus,
      needsPreparation: listOrder?.needsPreparation ?? true,
    ),
    items: const [
      VendorOrderApiLineItem(
        name: 'Paneer Butter Masala',
        quantity: 2,
        lineTotalMinor: 32000,
      ),
      VendorOrderApiLineItem(
        name: 'Tandoori Roti',
        quantity: 4,
        lineTotalMinor: 8000,
      ),
    ],
    taxesMinor: 5000,
    deliveryFeeMinor: 0,
    deliveryAddress: 'Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal',
    paymentMethodLabel: 'GPay',
    actions: actions,
  );
}

int _minorFromLabel(String label) {
  final digits = label.replaceAll(RegExp(r'[^\d]'), '');
  final rupees = int.tryParse(digits) ?? 0;
  return rupees * 100;
}
