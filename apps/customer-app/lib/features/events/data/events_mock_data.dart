import 'events_repository.dart';

/// Demo events when the API is off or returns no rows (placeholder discovery).
abstract final class EventsMockData {
  static final _now = DateTime.now();

  static List<LocalEvent> sampleEvents() {
    // ponytail: no lat/lng so the 5 km client filter still shows placeholders at any pin.
    return [
      LocalEvent(
        id: 'mock-open-mic',
        title: 'Lake Drive Open Mic',
        venueName: 'Boat Club',
        startsAt: _now.add(const Duration(days: 2, hours: 19)),
        description: 'Acoustic open mic night by the lake.',
        imageUrl: 'assets/images/categories/events.webp',
        ticketPriceMinor: 19900,
        city: 'Upper Lake · 4.6 km',
        status: 'PUBLISHED',
        address: 'Lake Drive',
      ),
      LocalEvent(
        id: 'mock-weekend-trek',
        title: 'Weekend Trek – Sunset Point',
        venueName: 'Hillview Adventures',
        startsAt: _now.add(const Duration(days: 4, hours: 6)),
        description: 'Guided trek to Sunset Point with breakfast.',
        imageUrl: 'assets/images/categories/fun.webp',
        ticketPriceMinor: 49900,
        city: 'Sunset Point · 12 km',
        status: 'PUBLISHED',
        address: 'Sunset Point trailhead',
      ),
      LocalEvent(
        id: 'mock-movie-night',
        title: 'Outdoor Movie Night',
        venueName: 'Riverside Park',
        startsAt: _now.add(const Duration(days: 3, hours: 19, minutes: 30)),
        description: 'Family movie under the stars.',
        imageUrl: 'assets/images/categories/events.webp',
        ticketPriceMinor: 9900,
        city: 'Riverside · 8.3 km',
        status: 'PUBLISHED',
        address: 'Riverside amphitheatre',
      ),
      LocalEvent(
        id: 'mock-standup',
        title: 'Friday Stand-up Comedy',
        venueName: 'Laugh Factory',
        startsAt: _now.add(const Duration(days: 5, hours: 21)),
        description: 'Local comics and open mic slots.',
        imageUrl: 'assets/images/categories/events.webp',
        ticketPriceMinor: 29900,
        city: 'City centre · 3.2 km',
        status: 'PUBLISHED',
      ),
      LocalEvent(
        id: 'mock-pottery',
        title: 'Pottery Workshop',
        venueName: 'Clay Studio',
        startsAt: _now.add(const Duration(days: 6, hours: 11)),
        description: 'Hands-on wheel throwing for beginners.',
        imageUrl: 'assets/images/categories/fun.webp',
        ticketPriceMinor: 79900,
        city: 'Arts district · 5.8 km',
        status: 'PUBLISHED',
      ),
      LocalEvent(
        id: 'mock-cricket',
        title: 'Sunday Cricket Meetup',
        venueName: 'Sports Arena',
        startsAt: _now.add(const Duration(days: 7, hours: 7)),
        description: 'Friendly turf cricket — all skill levels.',
        imageUrl: 'assets/images/categories/fun.webp',
        ticketPriceMinor: 0,
        city: 'Sports complex · 6.1 km',
        status: 'PUBLISHED',
      ),
    ];
  }
}
