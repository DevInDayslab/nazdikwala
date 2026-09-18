import '../domain/vendor_order.dart';
import '../domain/vendor_order_api.dart';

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

String vendorOrderListBucket(String orderStatus) {
  return switch (orderStatus) {
    'PENDING_VENDOR_ACCEPTANCE' => 'pending',
    'CONFIRMED' || 'PACKING' || 'OUT_FOR_DELIVERY' || 'DISPUTED' => 'active',
    _ => 'completed',
  };
}

bool vendorOrderNumbersMatch(String left, String right) {
  String normalize(String value) {
    final trimmed = value.trim();
    return trimmed.startsWith('#') ? trimmed : '#$trimmed';
  }

  return normalize(left) == normalize(right);
}

List<VendorOrder> upsertVendorOrder(List<VendorOrder> list, VendorOrder order) {
  return [order, ...removeVendorOrder(list, order)];
}

List<VendorOrder> removeVendorOrder(List<VendorOrder> list, VendorOrder order) {
  return list
      .where((entry) {
        final entryId = entry.id?.trim();
        final orderId = order.id?.trim();
        if (entryId != null &&
            entryId.isNotEmpty &&
            orderId != null &&
            orderId.isNotEmpty) {
          return entryId != orderId;
        }
        return !vendorOrderNumbersMatch(entry.orderNumber, order.orderNumber);
      })
      .toList(growable: false);
}

VendorOrdersState applyVendorOrderToState(
  VendorOrdersState current,
  VendorOrderApiDetail detail,
) {
  final order = detail.summary.toVendorOrder();
  final pending = removeVendorOrder(current.pending, order);
  final active = removeVendorOrder(current.active, order);
  final completed = removeVendorOrder(current.completed, order);
  final bucket = vendorOrderListBucket(detail.summary.orderStatus);

  return current.copyWith(
    pending: bucket == 'pending' ? upsertVendorOrder(pending, order) : pending,
    active: bucket == 'active' ? upsertVendorOrder(active, order) : active,
    completed:
        bucket == 'completed' ? upsertVendorOrder(completed, order) : completed,
    orderDetailsById: {
      ...current.orderDetailsById,
      detail.summary.id: detail,
    },
  );
}
