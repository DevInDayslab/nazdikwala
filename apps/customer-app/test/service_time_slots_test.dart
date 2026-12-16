import 'package:customer_app/features/services/data/service_time_slots.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('slots follow opening hours and drop times already passed', () {
    final slots = serviceTimeSlots(
      date: DateTime(2026, 8, 19),
      opensAt: '09:00:00',
      closesAt: '14:00:00',
      now: DateTime(2026, 8, 19, 10),
    );

    expect(slots.map((s) => s.label), ['9:00 AM', '11:00 AM', '1:00 PM']);
    expect(slots.map((s) => s.isAvailable), [false, true, true]);
  });
}
