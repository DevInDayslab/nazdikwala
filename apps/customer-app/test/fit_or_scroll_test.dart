import 'package:customer_app/core/widgets/fit_or_scroll.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  double width(int count, {double available = 358}) => fitOrScrollItemWidth(
    available: available,
    count: count,
    minItemWidth: 72,
    gap: 8,
  );

  test('spreads items that fit and scrolls with a peek when they do not', () {
    expect(width(4), 83.5);
    expect(width(4, available: 326), 75.5);
    expect(width(5), closeTo(72.4, 0.1));
    expect(width(10), closeTo(72.4, 0.1));
    expect(width(0), 0);
  });
}
