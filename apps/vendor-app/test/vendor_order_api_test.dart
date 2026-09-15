import 'package:flutter_test/flutter_test.dart';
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
  });
}
