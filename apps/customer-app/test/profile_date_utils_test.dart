import 'package:customer_app/features/profile/data/profile_date_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('toApiDateOfBirth keeps the selected calendar day in UTC', () {
    expect(
      ProfileDateUtils.toApiDateOfBirth(DateTime(1998, 4, 12)),
      '1998-04-12T00:00:00.000Z',
    );
  });

  test('parseDateOfBirth returns a date-only value', () {
    expect(
      ProfileDateUtils.parseDateOfBirth('1998-04-12T00:00:00.000Z'),
      DateTime(1998, 4, 12),
    );
  });
}
