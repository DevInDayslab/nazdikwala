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
    expect(dashboard.nextExpiryAt, isNotNull);
  });
}
