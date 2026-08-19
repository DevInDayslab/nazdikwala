import 'package:customer_app/features/services/data/services_mock_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dateOptions maps Saturday and Sunday without throwing', () {
    final dates = ServicesMockData.dateOptions(from: DateTime(2026, 8, 19));

    expect(dates, hasLength(5));
    expect(dates.map((date) => date.dayLabel).toList(), [
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ]);
  });
}
