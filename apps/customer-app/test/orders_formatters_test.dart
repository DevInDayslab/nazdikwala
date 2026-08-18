import 'package:customer_app/features/orders/data/orders_formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats rupees with Indian grouping', () {
    expect(OrdersFormatters.inr(680), '₹680');
    expect(OrdersFormatters.inr(47499), '₹47,499');
  });

  test('formats ordinal dates for the orders list', () {
    expect(
      OrdersFormatters.ordinalDate(DateTime(2026, 6, 21)),
      '21st Jun, 2026',
    );
    expect(
      OrdersFormatters.ordinalDate(DateTime(2026, 6, 12)),
      '12th Jun, 2026',
    );
    expect(OrdersFormatters.ordinalDate(DateTime(2026, 5, 2)), '2nd May, 2026');
  });
}
