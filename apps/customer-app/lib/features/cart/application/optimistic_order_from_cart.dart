import '../../orders/data/orders_models.dart';
import '../data/cart_models.dart';
import '../data/checkout_constants.dart';

const pendingPlaceOrderIdPrefix = 'pending-place-';

bool isPendingPlaceOrderId(String orderId) =>
    orderId.startsWith(pendingPlaceOrderIdPrefix);

String newPendingPlaceOrderId() =>
    '$pendingPlaceOrderIdPrefix${DateTime.now().microsecondsSinceEpoch}';

OrderDetail buildOptimisticOrderDetail({
  required String pendingOrderId,
  required CartSellerGroup group,
  required CheckoutPaymentMethod paymentMethod,
  required String fulfillmentTypeApi,
  required int totalPayable,
  required int deliveryFee,
  required int couponDiscountRupees,
  String? deliveryAddress,
  String? couponLabel,
}) {
  final first = group.items.first;
  final pickup = fulfillmentTypeApi == 'SELF_PICKUP';
  final now = DateTime.now();

  return OrderDetail(
    id: pendingOrderId,
    orderNumber: '···',
    shopId: group.sellerId,
    shopName: group.sellerName,
    nazdikwalaId: '',
    locality: 'Near you',
    imageColor: first.imageColor,
    placeholderIcon: first.placeholderIcon,
    imageUrl: first.imageUrl,
    activityType: pickup
        ? OrderActivityType.pickup
        : OrderActivityType.delivery,
    fulfillmentType: pickup
        ? OrderFulfillmentType.selfPickup
        : OrderFulfillmentType.vendorDelivery,
    paymentMode: switch (paymentMethod) {
      CheckoutPaymentMethod.upi => OrderPaymentMode.directUpi,
      CheckoutPaymentMethod.razorpay => OrderPaymentMode.razorpay,
      CheckoutPaymentMethod.cod => OrderPaymentMode.cod,
    },
    paymentStatus: OrderPaymentStatus.pending,
    bill: OrderBillBreakdown(
      subtotal: group.itemTotal,
      deliveryFee: deliveryFee,
      discountAmount: couponDiscountRupees,
      totalAmount: totalPayable,
    ),
    items: [
      for (final item in group.items)
        OrderLineItem(
          quantity: item.quantity,
          name: item.productName,
          unitPrice: item.unitPrice,
          mrp: item.mrp,
          lineTotal: item.lineTotal,
        ),
    ],
    placedAt: now,
    savedAmount: group.totalSavings > 0 ? group.totalSavings : null,
    deliveryAddress: deliveryAddress,
    couponLabel: couponLabel,
    currentStage: OrderStage.initiated,
    rawOrderStatus: 'PENDING_VENDOR_ACCEPTANCE',
    actions: const ['cancel_order'],
  );
}

ActiveOrder buildOptimisticActiveOrder({
  required String pendingOrderId,
  required CartSellerGroup group,
  required String fulfillmentTypeApi,
  required int totalPayable,
}) {
  final first = group.items.first;
  final pickup = fulfillmentTypeApi == 'SELF_PICKUP';
  final now = DateTime.now();

  return ActiveOrder(
    id: pendingOrderId,
    orderNumber: '···',
    productName: group.sellerName,
    sellerName: group.sellerName,
    imageColor: first.imageColor,
    placeholderIcon: first.placeholderIcon,
    imageUrl: first.imageUrl,
    currentStage: OrderStage.initiated,
    activityType: pickup
        ? OrderActivityType.pickup
        : OrderActivityType.delivery,
    locality: 'Near you',
    totalAmount: totalPayable,
    placedAt: now,
    statusLabel: 'Order placed',
    shopId: group.sellerId,
    itemCount: group.itemCount,
    items: [
      for (final item in group.items)
        OrderLineItem(
          quantity: item.quantity,
          name: item.productName,
          unitPrice: item.unitPrice,
          mrp: item.mrp,
          lineTotal: item.lineTotal,
        ),
    ],
  );
}
