import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/orders/domain/new_order_request.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/orders/domain/vendor_order_api.dart';

void main() {
  test('order detail resolves itemCount from line items when missing', () {
    final detail = VendorOrderApiDetail.fromJson({
      'id': 'order-items',
      'orderNumber': 'NW-1',
      'orderStatus': 'PACKING',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 1300,
      'customer': {'name': 'Saksham Kochhar', 'phone': '9876543210'},
      'items': [
        {'name': 'Test product', 'quantity': 1, 'lineTotalMinor': 1300},
      ],
      'bill': {'taxAmountMinor': 0},
    });

    expect(detail.summary.itemCount, 1);
    expect(detail.summary.toVendorOrder().itemCount, 1);
  });

  test('order detail maps nested customer name and phone', () {
    final detail = VendorOrderApiDetail.fromJson({
      'id': 'order-1',
      'orderNumber': 'NW-1789460171576-7216',
      'orderStatus': 'DELIVERED',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 18000,
      'paymentMode': 'COD',
      'paymentStatus': 'PAID',
      'customer': {
        'name': 'Saksham Kochhar',
        'phone': '9876543210',
        'imageUrl': null,
      },
      'items': [
        {'name': 'Apple 1kg', 'quantity': 1, 'lineTotalMinor': 18000},
      ],
      'bill': {'taxAmountMinor': 0},
    });

    final mapped = detail.toOrderDetails();
    expect(mapped.customerName, 'Saksham Kochhar');
    expect(mapped.customerInitials, 'SK');
    expect(mapped.phoneLabel, '+91 98765 43210');
    expect(mapped.phoneE164, '+919876543210');
    expect(mapped.fulfillmentLabel, 'Self-pickup');
    expect(mapped.customerSubtitle, 'Customer will collect from your shop');
    expect(mapped.distanceLabel, 'Customer will collect from your shop');
    expect(vendorFulfilledChipLabel(isPickup: true), 'PICKED UP');
    expect(vendorFulfilledChipLabel(isPickup: false), 'DELIVERED');
  });

  test('maps delivery fee, total, and shop distance for accept', () {
    final detail = VendorOrderApiDetail.fromJson({
      'id': 'order-2',
      'orderNumber': 'NW-2',
      'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
      'fulfillmentType': 'VENDOR_DELIVERY',
      'totalAmountMinor': 24900,
      'paymentMode': 'DIRECT_UPI',
      'paymentStatus': 'PENDING',
      'distance': '1.4 km',
      'customer': {'name': 'Rahul Sharma', 'phone': '9812344556'},
      'items': [
        {'name': 'Milk', 'quantity': 1, 'lineTotalMinor': 20000},
      ],
      'bill': {'taxAmountMinor': 0, 'deliveryFeeMinor': 4900},
    });

    final request = detail.toNewOrderRequest();
    expect(request.deliveryFeeMinor, 4900);
    expect(request.totalAmountMinor, 24900);
    expect(request.isDelivery, isTrue);
    expect(request.fulfillmentLabel, 'Merchant delivery');
    expect(request.shopDistanceLabel, '1.4 km');
    expect(request.distanceLabel, '1.4 km away');
    expect(request.shopDistanceCopy, 'Customer is 1.4 km from your shop');
    expect(request.totalMinorFor(9900), 29900);
  });

  test(
    'pickup accept mapping uses collect copy instead of missing address',
    () {
      final detail = VendorOrderApiDetail.fromJson({
        'id': 'order-3',
        'orderNumber': 'NW-3',
        'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
        'fulfillmentType': 'SELF_PICKUP',
        'totalAmountMinor': 18000,
        'paymentMode': 'COD',
        'paymentStatus': 'PENDING',
        'customer': {'name': 'Neha Gupta', 'phone': '9800000000'},
        'items': [
          {'name': 'Biryani', 'quantity': 1, 'lineTotalMinor': 18000},
        ],
        'bill': {'taxAmountMinor': 0},
      });

      final request = detail.toNewOrderRequest();
      expect(request.isDelivery, isFalse);
      expect(request.isPickup, isTrue);
      expect(request.fulfillmentLabel, 'Self-pickup');
      expect(request.headerSubtitle, 'Customer will collect from your shop');
      expect(request.distanceLabel, 'Customer will collect from your shop');
      expect(request.deliveryAddress, 'Customer will pick up at your shop');
    },
  );

  test('EXPIRED CANCELLED and REJECTED do not map to preparing', () {
    VendorOrderApiSummary summary(String status) {
      return VendorOrderApiSummary.fromJson({
        'id': 'order-$status',
        'orderNumber': 'NW-$status',
        'orderStatus': status,
        'fulfillmentType': 'SELF_PICKUP',
        'totalAmountMinor': 29300,
        'customerName': 'Saksham Kochhar',
        'itemSummaries': ['9x Amul Milk 500ml'],
      });
    }

    expect(
      summary('EXPIRED').toVendorOrder().status,
      VendorListOrderStatus.notAccepted,
    );
    expect(
      summary('CANCELLED').toVendorOrder().status,
      VendorListOrderStatus.cancelled,
    );
    expect(
      summary('REJECTED').toVendorOrder().status,
      VendorListOrderStatus.rejected,
    );
  });

  test('EXPIRED detail is terminal and cannot start preparing', () {
    final detail = VendorOrderApiDetail.fromJson({
      'id': 'order-expired',
      'orderNumber': 'NW-EXPIRED',
      'orderStatus': 'EXPIRED',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 29300,
      'paymentMode': 'COD',
      'paymentStatus': 'PENDING',
      'customer': {'name': 'Saksham Kochhar', 'phone': '9876543210'},
      'items': [
        {'name': 'Amul Milk 500ml', 'quantity': 9, 'lineTotalMinor': 29300},
      ],
      'bill': {'taxAmountMinor': 0},
    });

    final mapped = detail.toOrderDetails();
    expect(mapped.isTerminal, isTrue);
    expect(mapped.statusTimelineLabel, 'Not accepted');
    expect(mapped.canMarkReadyForPickup, isFalse);
    expect(mapped.canMarkOutForDelivery, isFalse);
  });

  test('pending accept window uses expiresAt and 5 minute fallback', () {
    final withExpiry = VendorOrderApiSummary.fromJson({
      'id': 'order-exp',
      'orderNumber': 'NW-EXP',
      'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 100,
      'expiresAt': DateTime.now()
          .add(const Duration(minutes: 5))
          .toUtc()
          .toIso8601String(),
      'needsPreparation': false,
    });
    final remaining = withExpiry.toVendorOrder().acceptWindow!;
    expect(remaining.inSeconds, greaterThan(4 * 60 + 50));
    expect(remaining.inSeconds, lessThanOrEqualTo(5 * 60));

    final missing = VendorOrderApiSummary.fromJson({
      'id': 'order-fallback',
      'orderNumber': 'NW-FB',
      'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
      'fulfillmentType': 'SELF_PICKUP',
      'totalAmountMinor': 100,
    });
    expect(missing.toVendorOrder().acceptWindow, const Duration(minutes: 5));
    expect(missing.needsPreparation, isTrue);
  });

  test('maps uploaded customer photo and keeps missing photos empty', () {
    final withPhoto = VendorOrderApiDetail.fromJson({
      'id': 'order-photo',
      'orderNumber': 'NW-PHOTO',
      'orderStatus': 'ACCEPTED',
      'fulfillmentType': 'VENDOR_DELIVERY',
      'totalAmountMinor': 10000,
      'customer': {
        'name': 'Rahul Sharma',
        'phone': '9812344556',
        'imageUrl': '/v1/media/avatar-1/content',
      },
      'items': [
        {'name': 'Milk', 'quantity': 1, 'lineTotalMinor': 10000},
      ],
      'bill': {'taxAmountMinor': 0},
    });
    expect(
      withPhoto.toOrderDetails().customerPhotoUrl,
      '/v1/media/avatar-1/content',
    );
    expect(
      withPhoto.toNewOrderRequest().customerPhotoUrl,
      '/v1/media/avatar-1/content',
    );
    expect(
      withPhoto.summary.toVendorOrder().customerPhotoUrl,
      '/v1/media/avatar-1/content',
    );

    final withoutPhoto = VendorOrderApiSummary.fromJson({
      'id': 'order-no-photo',
      'orderNumber': 'NW-NP',
      'orderStatus': 'ACCEPTED',
      'fulfillmentType': 'VENDOR_DELIVERY',
      'totalAmountMinor': 100,
      'customer': {'name': 'Rahul Sharma', 'phone': '9812344556'},
    });
    expect(withoutPhoto.toVendorOrder().customerPhotoUrl, isNull);
  });

  test('list shell maps pending order without waiting on detail', () {
    const order = VendorOrder(
      id: 'order-pending',
      orderNumber: '#1032',
      customerName: 'Rahul Sharma',
      itemCount: 2,
      totalLabel: '₹450',
      status: VendorListOrderStatus.pending,
      deliveryType: VendorOrderDeliveryType.delivery,
      distanceLabel: '1.2 km',
      itemSummaries: ['2x Paneer Butter Masala', '4x Tandoori Roti'],
    );

    final request = NewOrderRequest.fromVendorOrder(order);
    expect(request.customerName, 'Rahul Sharma');
    expect(request.customerInitials, 'RS');
    expect(request.items, hasLength(2));
    expect(request.items.first.displayName, '2x Paneer Butter Masala');
    expect(request.totalLabel, '₹450');
    expect(request.phoneE164, isEmpty);
  });
}
