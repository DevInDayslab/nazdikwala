import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/dashboard/domain/vendor_dashboard.dart';

void main() {
  test('VendorDashboard.fromJson maps backend dashboard payload', () {
    final dashboard = VendorDashboard.fromJson({
      'todaySalesMinor': 1245000,
      'ordersCount': 18,
      'pendingCount': 2,
      'catalogProductCount': 12,
      'adSpendMinor': 0,
      'nextExpiryAt': DateTime.now()
          .add(const Duration(minutes: 3, seconds: 45))
          .toIso8601String(),
      'recentOrders': [
        {
          'id': 'order-1',
          'customerName': 'Rahul Sharma',
          'orderNumber': '#1032',
          'itemCount': 2,
          'orderStatus': 'PENDING_VENDOR_ACCEPTANCE',
          'fulfillmentType': 'SELF_PICKUP',
        },
      ],
    });

    expect(dashboard.todaysSales, '₹12450');
    expect(dashboard.ordersToday, '18');
    expect(dashboard.pendingRequestCount, 2);
    expect(dashboard.catalogViews, '12');
    expect(dashboard.adSpend, '₹0');
    expect(dashboard.recentOrders, hasLength(1));
    expect(dashboard.recentOrders.first.orderId, 'order-1');
    expect(dashboard.recentOrders.first.fulfillmentLabel, 'Self-pickup');
    expect(dashboard.nextExpiryAt, isNotNull);
  });

  test('direct UPI pending CONFIRMED recent order chip is awaiting payment', () {
    final order = VendorDashboardRecentOrder.fromJson({
      'id': 'order-upi',
      'customerName': 'Saksham',
      'orderNumber': '#NW-1',
      'itemCount': 1,
      'orderStatus': 'CONFIRMED',
      'paymentMode': 'DIRECT_UPI',
      'paymentStatus': 'PENDING',
      'needsPreparation': false,
      'fulfillmentType': 'SELF_PICKUP',
    });
    expect(order.statusChip.label, 'AWAITING PAYMENT');
  });

  test('EXPIRED recent order maps to not accepted', () {
    final dashboard = VendorDashboard.fromJson({
      'todaySalesMinor': 29300,
      'ordersCount': 1,
      'pendingCount': 0,
      'catalogProductCount': 3,
      'adSpendMinor': 0,
      'recentOrders': [
        {
          'id': 'order-expired',
          'customerName': 'Saksham Kochhar',
          'orderNumber': '#NW-1789669292121-4773',
          'itemCount': 3,
          'orderStatus': 'EXPIRED',
          'fulfillmentType': 'SELF_PICKUP',
        },
      ],
    });

    expect(dashboard.pendingRequestCount, 0);
    expect(
      dashboard.recentOrders.first.status,
      VendorDashboardOrderStatus.notAccepted,
    );
  });
}
