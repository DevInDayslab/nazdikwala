import 'package:customer_app/features/events/data/events_repository.dart';
import 'package:customer_app/features/events/presentation/events_filters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('inferEventCategoryId maps comedy and trek titles', () {
    final comedy = LocalEvent(
      id: '1',
      title: 'Friday Stand-up Comedy',
      venueName: 'Hall',
      startsAt: DateTime(2026, 1, 1),
    );
    final trek = LocalEvent(
      id: '2',
      title: 'Weekend Trek',
      venueName: 'Club',
      startsAt: DateTime(2026, 1, 1),
    );
    expect(inferEventCategoryId(comedy), 'comedy');
    expect(inferEventCategoryId(trek), 'adventure');
    expect(
      matchesEventCategory(comedy, EventDiscoveryCategory.comedy),
      isTrue,
    );
  });
}
