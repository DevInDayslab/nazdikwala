import '../domain/vendor_order.dart';
import '../domain/vendor_order_api.dart';

VendorOrderApiSummary copyVendorOrderApiSummary(
  VendorOrderApiSummary base, {
  String? orderStatus,
  String? paymentStatus,
}) {
  return VendorOrderApiSummary(
    id: base.id,
    orderNumber: base.orderNumber,
    orderStatus: orderStatus ?? base.orderStatus,
    fulfillmentType: base.fulfillmentType,
    totalAmountMinor: base.totalAmountMinor,
    customerName: base.customerName,
    customerPhone: base.customerPhone,
    customerPhotoUrl: base.customerPhotoUrl,
    itemCount: base.itemCount,
    itemSummaries: base.itemSummaries,
    distanceLabel: base.distanceLabel,
    expiresAt: base.expiresAt,
    paymentStatus: paymentStatus ?? base.paymentStatus,
    paymentMode: base.paymentMode,
    createdAt: base.createdAt,
    needsPreparation: base.needsPreparation,
  );
}

VendorOrderApiDetail patchVendorOrderDetail(
  VendorOrderApiDetail base, {
  String? orderStatus,
  String? paymentStatus,
  String? riderName,
  String? riderPhone,
  List<String>? actions,
  String? platformDeliveryStatus,
  bool clearPendingRefund = false,
}) {
  return VendorOrderApiDetail(
    summary: copyVendorOrderApiSummary(
      base.summary,
      orderStatus: orderStatus,
      paymentStatus: paymentStatus,
    ),
    items: base.items,
    taxesMinor: base.taxesMinor,
    deliveryFeeMinor: base.deliveryFeeMinor,
    deliveryAddress: base.deliveryAddress,
    customerNotes: base.customerNotes,
    riderName: riderName ?? base.riderName,
    riderPhone: riderPhone ?? base.riderPhone,
    paymentMethodLabel: base.paymentMethodLabel,
    actions: actions ?? base.actions,
    platformDeliveryStatus:
        platformDeliveryStatus ?? base.platformDeliveryStatus,
    platformPartnerName: base.platformPartnerName,
    pendingRefundId: clearPendingRefund ? null : base.pendingRefundId,
  );
}

VendorOrderApiDetail optimisticAcceptedDetail(
  VendorOrderApiDetail base, {
  int? deliveryFeeMinor,
}) {
  final patched = patchVendorOrderDetail(
    base,
    orderStatus: 'CONFIRMED',
    paymentStatus: base.summary.paymentStatus ?? 'PENDING',
  );
  final fee = deliveryFeeMinorFromDetail(base, deliveryFeeMinor);
  if (fee == null || fee == patched.deliveryFeeMinor) return patched;
  return VendorOrderApiDetail(
    summary: patched.summary,
    items: patched.items,
    taxesMinor: patched.taxesMinor,
    deliveryFeeMinor: fee,
    deliveryAddress: patched.deliveryAddress,
    customerNotes: patched.customerNotes,
    riderName: patched.riderName,
    riderPhone: patched.riderPhone,
    paymentMethodLabel: patched.paymentMethodLabel,
    actions: patched.actions,
    platformDeliveryStatus: patched.platformDeliveryStatus,
    platformPartnerName: patched.platformPartnerName,
    pendingRefundId: patched.pendingRefundId,
  );
}

VendorOrderApiDetail optimisticOrderStatusDetail(
  VendorOrderApiDetail base,
  String toStatus, {
  String? riderName,
  String? riderPhone,
}) {
  return patchVendorOrderDetail(
    base,
    orderStatus: toStatus,
    riderName: riderName,
    riderPhone: riderPhone,
  );
}

VendorOrderApiDetail optimisticPaymentConfirmationDetail(
  VendorOrderApiDetail base, {
  required bool received,
}) {
  final paymentStatus = received ? 'VENDOR_PAYMENT_CONFIRMED' : 'DISPUTED';
  final actions = received
      ? base.actions.where((action) => action != 'vendor_confirm_payment').toList()
      : base.actions;
  return patchVendorOrderDetail(
    base,
    paymentStatus: paymentStatus,
    actions: actions,
  );
}

VendorOrderApiDetail optimisticRejectedDetail(VendorOrderApiDetail base) {
  return patchVendorOrderDetail(base, orderStatus: 'REJECTED');
}

VendorOrderApiDetail fallbackDetailFromOrder(
  VendorOrder order,
  String orderId, {
  required String orderStatus,
  String? paymentStatus,
}) {
  final orderNumber = order.orderNumber.replaceAll('#', '');
  return VendorOrderApiDetail(
    summary: VendorOrderApiSummary(
      id: orderId,
      orderNumber: orderNumber,
      orderStatus: orderStatus,
      fulfillmentType: order.fulfillmentTypeCode ?? 'VENDOR_DELIVERY',
      totalAmountMinor: 0,
      customerName: order.customerName,
      itemCount: order.itemCount,
      itemSummaries: order.itemSummaries,
      distanceLabel: order.distanceLabel,
      expiresAt: order.expiresAt,
      paymentStatus: paymentStatus ?? order.paymentStatus,
      paymentMode: order.paymentMode,
      needsPreparation: order.needsPreparation,
    ),
    items: const [],
  );
}

int? deliveryFeeMinorFromDetail(VendorOrderApiDetail base, int? deliveryFeeMinor) {
  if (deliveryFeeMinor != null) return deliveryFeeMinor;
  return base.deliveryFeeMinor;
}
