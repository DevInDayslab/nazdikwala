import '../../../core/constants/customer_preview_photos.dart';

enum VendorListOrderStatus {
  pending,
  preparing,
  outForDelivery,
  delivered,
  notAccepted,
  cancelled,
  rejected,
}

enum VendorOrderStatusChipStyle {
  pending,
  preparing,
  outForDelivery,
  delivered,
  terminal,
  awaitingPayment,
  confirmPayment,
  readyForPickup,
  accepted,
}

class VendorOrderStatusChip {
  const VendorOrderStatusChip({
    required this.label,
    required this.style,
  });

  final String label;
  final VendorOrderStatusChipStyle style;
}

VendorOrderStatusChip resolveVendorOrderStatusChip({
  required VendorListOrderStatus status,
  String? orderStatus,
  String? paymentMode,
  String? paymentStatus,
  bool needsPreparation = true,
  bool isPickup = false,
}) {
  if (paymentMode == 'DIRECT_UPI' &&
      paymentStatus == 'PENDING' &&
      orderStatus == 'CONFIRMED') {
    return const VendorOrderStatusChip(
      label: 'AWAITING PAYMENT',
      style: VendorOrderStatusChipStyle.awaitingPayment,
    );
  }
  if (paymentMode == 'DIRECT_UPI' &&
      (paymentStatus == 'CUSTOMER_MARKED_PAID' ||
          paymentStatus == 'DISPUTED')) {
    return const VendorOrderStatusChip(
      label: 'CONFIRM PAYMENT',
      style: VendorOrderStatusChipStyle.confirmPayment,
    );
  }
  if (!needsPreparation &&
      (orderStatus == 'CONFIRMED' || orderStatus == 'PACKING')) {
    return VendorOrderStatusChip(
      label: isPickup ? 'READY FOR PICKUP' : 'ACCEPTED',
      style: isPickup
          ? VendorOrderStatusChipStyle.readyForPickup
          : VendorOrderStatusChipStyle.accepted,
    );
  }
  return switch (status) {
    VendorListOrderStatus.pending => const VendorOrderStatusChip(
      label: 'PENDING',
      style: VendorOrderStatusChipStyle.pending,
    ),
    VendorListOrderStatus.preparing => const VendorOrderStatusChip(
      label: 'PREPARING',
      style: VendorOrderStatusChipStyle.preparing,
    ),
    VendorListOrderStatus.outForDelivery => const VendorOrderStatusChip(
      label: 'OUT FOR DELIVERY',
      style: VendorOrderStatusChipStyle.outForDelivery,
    ),
    VendorListOrderStatus.delivered => VendorOrderStatusChip(
      label: vendorFulfilledChipLabel(isPickup: isPickup),
      style: VendorOrderStatusChipStyle.delivered,
    ),
    VendorListOrderStatus.notAccepted => const VendorOrderStatusChip(
      label: 'NOT ACCEPTED',
      style: VendorOrderStatusChipStyle.terminal,
    ),
    VendorListOrderStatus.cancelled => const VendorOrderStatusChip(
      label: 'CANCELLED',
      style: VendorOrderStatusChipStyle.terminal,
    ),
    VendorListOrderStatus.rejected => const VendorOrderStatusChip(
      label: 'REJECTED',
      style: VendorOrderStatusChipStyle.terminal,
    ),
  };
}

enum VendorOrderDeliveryType { pickup, delivery }

const pickupCollectCopy = 'Customer will collect from your shop';
const pickupAddressCopy = 'Customer will pick up at your shop';

bool vendorIsPickup(String? fulfillmentType) =>
    fulfillmentType == 'SELF_PICKUP';

String vendorFulfillmentLabel(String? fulfillmentType) {
  return switch (fulfillmentType) {
    'SELF_PICKUP' => 'Self-pickup',
    'PARTNER_DELIVERY' => 'Nazdikwala delivery',
    _ => 'Merchant delivery',
  };
}

/// Terminal fulfillment chip: pickup is collected at the shop, not delivered.
String vendorFulfilledChipLabel({required bool isPickup}) =>
    isPickup ? 'PICKED UP' : 'DELIVERED';

String vendorFulfillmentTypeFromDelivery(VendorOrderDeliveryType type) {
  return type == VendorOrderDeliveryType.pickup
      ? 'SELF_PICKUP'
      : 'VENDOR_DELIVERY';
}

const acceptWindowFallback = Duration(minutes: 5);

Duration remainingAcceptWindow(DateTime? expiresAt) {
  if (expiresAt == null) return acceptWindowFallback;
  final remaining = expiresAt.difference(DateTime.now());
  if (remaining.isNegative) return Duration.zero;
  return remaining;
}

class VendorOrder {
  const VendorOrder({
    this.id,
    required this.orderNumber,
    required this.customerName,
    required this.itemCount,
    required this.totalLabel,
    required this.status,
    required this.deliveryType,
    this.fulfillmentType,
    this.customerPhotoUrl,
    this.distanceLabel,
    this.itemSummaries = const [],
    this.acceptWindow,
    this.expiresAt,
    this.paymentStatus,
    this.paymentMode,
    this.orderStatus,
    this.needsPreparation = true,
  });

  /// Backend order UUID; preview orders use ids like `preview-1032`.
  final String? id;

  final String orderNumber;
  final String customerName;
  final String? customerPhotoUrl;
  final int itemCount;
  final String totalLabel;
  final VendorListOrderStatus status;
  final VendorOrderDeliveryType deliveryType;

  /// API `fulfillmentType`; inferred from [deliveryType] when omitted.
  final String? fulfillmentType;

  /// Distance to customer when delivery; null for pickup or unknown.
  final String? distanceLabel;

  /// Short line-item labels for list cards, e.g. `2x Paneer Butter Masala`.
  final List<String> itemSummaries;

  /// Remaining accept window for pending orders; null when not applicable.
  final Duration? acceptWindow;

  /// Server expiry for the accept window; used to tick remaining time live.
  final DateTime? expiresAt;

  final String? paymentStatus;
  final String? paymentMode;

  /// Raw API `orderStatus` (e.g. CONFIRMED, PACKING).
  final String? orderStatus;
  final bool needsPreparation;

  bool get needsPaymentConfirmation =>
      paymentMode == 'DIRECT_UPI' &&
      (paymentStatus == 'CUSTOMER_MARKED_PAID' || paymentStatus == 'DISPUTED');

  bool get isAwaitingCustomerPayment =>
      paymentMode == 'DIRECT_UPI' &&
      paymentStatus == 'PENDING' &&
      orderStatus == 'CONFIRMED';

  VendorOrderStatusChip get statusChip => resolveVendorOrderStatusChip(
        status: status,
        orderStatus: orderStatus,
        paymentMode: paymentMode,
        paymentStatus: paymentStatus,
        needsPreparation: needsPreparation,
        isPickup: isPickup,
      );

  bool get isPending => status == VendorListOrderStatus.pending;

  bool get isActive =>
      status == VendorListOrderStatus.preparing ||
      status == VendorListOrderStatus.outForDelivery;

  bool get isCompleted =>
      status == VendorListOrderStatus.delivered ||
      status == VendorListOrderStatus.notAccepted ||
      status == VendorListOrderStatus.cancelled ||
      status == VendorListOrderStatus.rejected;

  bool get hasItemSummaries => itemSummaries.isNotEmpty;

  String get itemCountLabel => itemCount == 1 ? '1 item' : '$itemCount items';

  String get titleLabel => '$orderNumber · $customerName';

  String get fulfillmentTypeCode =>
      fulfillmentType ?? vendorFulfillmentTypeFromDelivery(deliveryType);

  bool get isPickup => vendorIsPickup(fulfillmentTypeCode);

  String get deliveryTypeLabel => vendorFulfillmentLabel(fulfillmentTypeCode);

  /// Type plus distance when available, e.g. `Merchant delivery · 1.2 km`.
  String get fulfillmentMetaLabel {
    final distance = distanceLabel?.trim();
    if (distance == null || distance.isEmpty) return deliveryTypeLabel;
    return '$deliveryTypeLabel · $distance';
  }
}

/// Preview list data until order APIs are wired.
abstract final class VendorOrderPreviewData {
  static const pending = <VendorOrder>[
    VendorOrder(
      id: 'preview-1032',
      orderNumber: '#1032',
      customerName: 'Rahul Sharma',
      customerPhotoUrl: CustomerPreviewPhotos.rahul,
      itemCount: 2,
      totalLabel: '₹450',
      status: VendorListOrderStatus.pending,
      deliveryType: VendorOrderDeliveryType.delivery,
      distanceLabel: '1.2 km',
      itemSummaries: ['2x Paneer Butter Masala', '4x Tandoori Roti'],
      acceptWindow: Duration(minutes: 3, seconds: 45),
    ),
  ];

  static const active = <VendorOrder>[
    VendorOrder(
      id: 'preview-1031',
      orderNumber: '#1031',
      customerName: 'Priya Nair',
      customerPhotoUrl: CustomerPreviewPhotos.priya,
      itemCount: 4,
      totalLabel: '₹680',
      status: VendorListOrderStatus.preparing,
      deliveryType: VendorOrderDeliveryType.delivery,
      distanceLabel: '0.8 km',
      itemSummaries: ['2x Paneer Butter Masala', '4x Tandoori Roti'],
    ),
    VendorOrder(
      id: 'preview-1029',
      orderNumber: '#1029',
      customerName: 'Aman Verma',
      customerPhotoUrl: CustomerPreviewPhotos.aman,
      itemCount: 1,
      totalLabel: '₹220',
      status: VendorListOrderStatus.outForDelivery,
      deliveryType: VendorOrderDeliveryType.delivery,
      distanceLabel: '1.5 km',
      itemSummaries: ['1x Cold Coffee'],
    ),
  ];

  static const completed = <VendorOrder>[
    VendorOrder(
      id: 'preview-1028',
      orderNumber: '#1028',
      customerName: 'Neha Gupta',
      customerPhotoUrl: CustomerPreviewPhotos.neha,
      itemCount: 3,
      totalLabel: '₹510',
      status: VendorListOrderStatus.delivered,
      deliveryType: VendorOrderDeliveryType.delivery,
      distanceLabel: '0.6 km',
      itemSummaries: ['1x Veg Thali', '2x Masala Chaas'],
    ),
    VendorOrder(
      id: 'preview-1025',
      orderNumber: '#1025',
      customerName: 'Vikram Singh',
      customerPhotoUrl: CustomerPreviewPhotos.vikram,
      itemCount: 2,
      totalLabel: '₹340',
      status: VendorListOrderStatus.delivered,
      deliveryType: VendorOrderDeliveryType.pickup,
      itemSummaries: ['1x Chicken Biryani', '1x Raita'],
    ),
  ];
}
