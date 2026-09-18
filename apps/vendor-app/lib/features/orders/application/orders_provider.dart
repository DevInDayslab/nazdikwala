import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../data/orders_repository_impl.dart';
import '../domain/order_details.dart';
import '../domain/payment_claim.dart';
import '../domain/vendor_order.dart';
import '../domain/vendor_order_api.dart';

final ordersRepositoryProvider = Provider<OrdersRepositoryImpl>(
  (ref) => OrdersRepositoryImpl(ref.watch(apiClientProvider)),
);

class VendorOrdersState {
  const VendorOrdersState({
    this.pending = const [],
    this.active = const [],
    this.completed = const [],
    this.orderDetailsById = const {},
  });

  final List<VendorOrder> pending;
  final List<VendorOrder> active;
  final List<VendorOrder> completed;
  final Map<String, VendorOrderApiDetail> orderDetailsById;

  VendorOrdersState copyWith({
    List<VendorOrder>? pending,
    List<VendorOrder>? active,
    List<VendorOrder>? completed,
    Map<String, VendorOrderApiDetail>? orderDetailsById,
  }) {
    return VendorOrdersState(
      pending: pending ?? this.pending,
      active: active ?? this.active,
      completed: completed ?? this.completed,
      orderDetailsById: orderDetailsById ?? this.orderDetailsById,
    );
  }
}

class OrdersNotifier extends AsyncNotifier<VendorOrdersState> {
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
    state = await AsyncValue.guard(() async {
      if (!AppConfig.useApi) {
        return const VendorOrdersState(
          pending: VendorOrderPreviewData.pending,
          active: VendorOrderPreviewData.active,
          completed: VendorOrderPreviewData.completed,
        );
      }
      return _loadAll();
    });
  }

  VendorOrderApiDetail? peekOrderDetail(String orderId) {
    return state.asData?.value.orderDetailsById[orderId];
  }

  Future<VendorOrderApiDetail> loadOrderDetail(String orderId) async {
    if (!AppConfig.useApi || orderId.startsWith('preview-')) {
      final detail = _previewDetailFor(orderId);
      final current = state.asData?.value ?? const VendorOrdersState();
      state = AsyncData(
        current.copyWith(
          orderDetailsById: {
            ...current.orderDetailsById,
            orderId: detail,
          },
        ),
      );
      return detail;
    }

    final detail = await ref.read(ordersRepositoryProvider).getOrder(orderId);
    final current = state.asData?.value ?? const VendorOrdersState();
    state = AsyncData(
      current.copyWith(
        orderDetailsById: {
          ...current.orderDetailsById,
          orderId: detail,
        },
      ),
    );
    return detail;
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
      final current = state.asData?.value ?? const VendorOrdersState();
      state = AsyncData(
        current.copyWith(
          orderDetailsById: {
            ...current.orderDetailsById,
            orderId: detail,
          },
        ),
      );
      return detail;
    }

    final detail = await ref.read(ordersRepositoryProvider).acceptOrder(
          vendorId,
          orderId,
          deliveryFeeMinor: deliveryFeeMinor,
        );
    await refresh();
    return detail;
  }

  Future<void> rejectOrder(VendorOrder order, {String? reason}) async {
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null || !AppConfig.useApi) return;
    final orderId = await _resolveOrderId(order);
    await ref
        .read(ordersRepositoryProvider)
        .rejectOrder(vendorId, orderId, reason: reason);
    await refresh();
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
      final current = state.asData?.value ?? const VendorOrdersState();
      state = AsyncData(
        current.copyWith(
          orderDetailsById: {
            ...current.orderDetailsById,
            orderId: detail,
          },
        ),
      );
      return detail.toOrderDetails();
    }
    final vendorId = ref.read(vendorIdProvider);
    if (vendorId == null) {
      throw StateError('Vendor profile is required to confirm payment');
    }
    await ref.read(ordersRepositoryProvider).confirmPayment(
          orderId,
          received: received,
          vendorId: vendorId,
        );
    final detail = await loadOrderDetail(orderId);
    await refresh();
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
    final detail = await ref
        .read(ordersRepositoryProvider)
        .updateOrderStatus(vendorId, orderId, toStatus);
    await refresh();
    return detail;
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
    final detail = await ref.read(ordersRepositoryProvider).updateRider(
          orderId,
          riderName: riderName,
          riderPhone: riderPhone,
        );
    await refresh();
    return detail;
  }

  Future<OrderDetails> assignPlatformDelivery(String orderId) async {
    final detail = await ref
        .read(ordersRepositoryProvider)
        .assignPlatformDelivery(orderId);
    await refresh();
    return detail.toOrderDetails();
  }

  Future<OrderDetails> confirmDirectUpiRefund(String orderId) async {
    await ref.read(ordersRepositoryProvider).confirmDirectUpiRefund(orderId);
    final detail = await ref.read(ordersRepositoryProvider).getOrder(orderId);
    await refresh();
    return detail.toOrderDetails();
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
