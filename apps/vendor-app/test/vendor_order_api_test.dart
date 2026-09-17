import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/orders/domain/vendor_order.dart';
import 'package:vendor_app/features/orders/domain/vendor_order_api.dart';

void main() {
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
        {
          'name': 'Apple 1kg',
          'quantity': 1,
          'lineTotalMinor': 18000,
        },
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

  test('pickup accept mapping uses collect copy instead of missing address', () {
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
  });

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
    expect(mapped.canMarkReadyForPickup, isFalse);
    expect(mapped.canMarkOutForDelivery, isFalse);
  });
}
