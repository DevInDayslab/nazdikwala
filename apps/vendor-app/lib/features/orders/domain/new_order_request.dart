import '../../../core/constants/customer_preview_photos.dart';
import 'vendor_order.dart';

class NewOrderLineItem {
  const NewOrderLineItem({
    required this.quantity,
    required this.name,
    required this.priceLabel,
  });

  final int quantity;
  final String name;
  final String priceLabel;

  String get displayName => '${quantity}x $name';
}

class NewOrderRequest {
  const NewOrderRequest({
    required this.customerName,
    required this.customerInitials,
    required this.distanceLabel,
    required this.phoneLabel,
    required this.phoneE164,
    required this.totalLabel,
    required this.items,
    required this.taxesLabel,
    required this.deliveryAddress,
    required this.acceptWindow,
    this.expiresAt,
    this.customerPhotoUrl,
    this.chatThreadId,
    this.shopDistanceLabel,
    this.deliveryFeeMinor = 0,
    this.totalAmountMinor = 0,
    this.fulfillmentType = 'VENDOR_DELIVERY',
  });

  final String customerName;
  final String customerInitials;
  final String? customerPhotoUrl;
  final String distanceLabel;
  final String? shopDistanceLabel;
  final String phoneLabel;
  final String phoneE164;
  final String totalLabel;
  final List<NewOrderLineItem> items;
  final String taxesLabel;
  final String deliveryAddress;
  final Duration acceptWindow;
  final DateTime? expiresAt;

  /// Optional inbox thread id used to open in-app chat for this customer.
  final String? chatThreadId;

  /// Onboarding default already on the order, in paise.
  final int deliveryFeeMinor;

  /// Order total in paise, including [deliveryFeeMinor].
  final int totalAmountMinor;

  final String fulfillmentType;

  bool get isDelivery => fulfillmentType != 'SELF_PICKUP';

  bool get isPickup => fulfillmentType == 'SELF_PICKUP';

  String get fulfillmentLabel => vendorFulfillmentLabel(fulfillmentType);

  String get headerSubtitle =>
      isPickup ? pickupCollectCopy : distanceLabel;

  String get shopDistanceCopy {
    final label = shopDistanceLabel?.trim();
    if (label == null || label.isEmpty) return 'Distance unavailable';
    return 'Customer is $label from your shop';
  }

  int totalMinorFor(int feeMinor) =>
      (totalAmountMinor <= 0
          ? 0
          : totalAmountMinor - deliveryFeeMinor) +
      feeMinor;

  /// Sample request used for UI preview until order APIs are wired.
  static const preview = NewOrderRequest(
    customerName: 'Rahul Sharma',
    customerInitials: 'RS',
    customerPhotoUrl: CustomerPreviewPhotos.rahul,
    distanceLabel: '1.2 km away',
    shopDistanceLabel: '1.2 km',
    phoneLabel: '+91 98123 44556',
    phoneE164: '+919812344556',
    totalLabel: '₹490',
    items: [
      NewOrderLineItem(
        quantity: 2,
        name: 'Paneer Butter Masala',
        priceLabel: '₹320',
      ),
      NewOrderLineItem(quantity: 4, name: 'Tandoori Roti', priceLabel: '₹80'),
    ],
    taxesLabel: '₹50',
    deliveryAddress: 'Shop No. 12, MP Nagar Zone 2, near Bus Stand, Bhopal',
    acceptWindow: Duration(minutes: 4, seconds: 32),
    chatThreadId: 'rahul',
    deliveryFeeMinor: 4000,
    totalAmountMinor: 49000,
  );
}
