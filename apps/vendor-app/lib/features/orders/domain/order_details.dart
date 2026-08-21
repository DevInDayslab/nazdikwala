import '../../../core/constants/customer_preview_photos.dart';
import 'new_order_request.dart';
import 'rider_assignment.dart';
import 'vendor_order.dart';

enum OrderFulfillmentStep { accepted, preparing, outForDelivery, delivered }

class OrderDetailsLineItem {
  const OrderDetailsLineItem({
    required this.quantity,
    required this.name,
    required this.priceLabel,
  });

  final int quantity;
  final String name;
  final String priceLabel;

  String get displayName => '${quantity}x $name';
}

class OrderDetails {
  const OrderDetails({
    required this.orderNumber,
    required this.customerName,
    required this.customerInitials,
    required this.distanceLabel,
    required this.phoneLabel,
    required this.phoneE164,
    required this.items,
    required this.taxesLabel,
    required this.totalLabel,
    required this.currentStep,
    required this.deliveryType,
    this.customerPhotoUrl,
    this.rider,
  });

  final String orderNumber;
  final String customerName;
  final String customerInitials;
  final String? customerPhotoUrl;
  final String distanceLabel;
  final String phoneLabel;
  final String phoneE164;
  final List<OrderDetailsLineItem> items;
  final String taxesLabel;
  final String totalLabel;
  final OrderFulfillmentStep currentStep;
  final VendorOrderDeliveryType deliveryType;
  final RiderAssignment? rider;

  String get titleLabel => 'Order $orderNumber';

  /// Shop is fulfilling delivery with its own staff (not pickup / platform).
  bool get isShopDelivery => deliveryType == VendorOrderDeliveryType.delivery;

  bool get canMarkReadyForPickup =>
      currentStep == OrderFulfillmentStep.preparing;

  bool get canMarkOutForDelivery =>
      currentStep == OrderFulfillmentStep.outForDelivery;

  /// Rider details are required before dispatch when the shop delivers.
  bool get requiresRiderAssignment => canMarkOutForDelivery && isShopDelivery;

  OrderDetails copyWith({
    OrderFulfillmentStep? currentStep,
    VendorOrderDeliveryType? deliveryType,
    RiderAssignment? rider,
    bool clearRider = false,
  }) {
    return OrderDetails(
      orderNumber: orderNumber,
      customerName: customerName,
      customerInitials: customerInitials,
      customerPhotoUrl: customerPhotoUrl,
      distanceLabel: distanceLabel,
      phoneLabel: phoneLabel,
      phoneE164: phoneE164,
      items: items,
      taxesLabel: taxesLabel,
      totalLabel: totalLabel,
      currentStep: currentStep ?? this.currentStep,
      deliveryType: deliveryType ?? this.deliveryType,
      rider: clearRider ? null : (rider ?? this.rider),
    );
  }

  OrderDetails advanceStep({RiderAssignment? rider}) {
    return switch (currentStep) {
      OrderFulfillmentStep.accepted => copyWith(
        currentStep: OrderFulfillmentStep.preparing,
      ),
      OrderFulfillmentStep.preparing => copyWith(
        currentStep: OrderFulfillmentStep.outForDelivery,
      ),
      OrderFulfillmentStep.outForDelivery => copyWith(
        currentStep: OrderFulfillmentStep.delivered,
        rider: rider,
      ),
      OrderFulfillmentStep.delivered => this,
    };
  }

  /// Sample preparing order matching the order-details mockup.
  static const preview = OrderDetails(
    orderNumber: '#1031',
    customerName: 'Priya Nair',
    customerInitials: 'PN',
    customerPhotoUrl: CustomerPreviewPhotos.priya,
    distanceLabel: '0.8 km',
    phoneLabel: '+91 98123 44556',
    phoneE164: '+919812344556',
    items: [
      OrderDetailsLineItem(
        quantity: 2,
        name: 'Paneer Butter Masala',
        priceLabel: '₹320',
      ),
      OrderDetailsLineItem(
        quantity: 4,
        name: 'Tandoori Roti',
        priceLabel: '₹80',
      ),
    ],
    taxesLabel: '₹20',
    totalLabel: '₹420',
    currentStep: OrderFulfillmentStep.preparing,
    deliveryType: VendorOrderDeliveryType.delivery,
  );

  static OrderDetails forListOrder(VendorOrder order) {
    if (order.orderNumber == preview.orderNumber) {
      return preview.copyWith(
        currentStep: _stepForListStatus(order.status),
        deliveryType: order.deliveryType,
      );
    }

    return OrderDetails(
      orderNumber: order.orderNumber,
      customerName: order.customerName,
      customerInitials: _initialsFor(order.customerName),
      customerPhotoUrl:
          order.customerPhotoUrl ??
          CustomerPreviewPhotos.forName(order.customerName),
      distanceLabel: '1.0 km',
      phoneLabel: '+91 98000 00000',
      phoneE164: '+919800000000',
      items: NewOrderRequest.preview.items
          .map(
            (item) => OrderDetailsLineItem(
              quantity: item.quantity,
              name: item.name,
              priceLabel: item.priceLabel,
            ),
          )
          .toList(growable: false),
      taxesLabel: '₹20',
      totalLabel: order.totalLabel,
      currentStep: _stepForListStatus(order.status),
      deliveryType: order.deliveryType,
    );
  }

  static OrderFulfillmentStep _stepForListStatus(VendorListOrderStatus status) {
    return switch (status) {
      VendorListOrderStatus.pending => OrderFulfillmentStep.accepted,
      VendorListOrderStatus.preparing => OrderFulfillmentStep.preparing,
      VendorListOrderStatus.outForDelivery =>
        OrderFulfillmentStep.outForDelivery,
      VendorListOrderStatus.delivered => OrderFulfillmentStep.delivered,
    };
  }

  static String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'NA';
    if (parts.length == 1) {
      final word = parts.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
