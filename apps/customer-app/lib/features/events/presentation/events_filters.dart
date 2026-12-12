import '../data/events_repository.dart';

enum EventDiscoveryCategory { all, music, comedy, adventure, workshops, sports }

enum EventsDateFilter { any, today, thisWeek }

enum EventsPriceFilter { any, free, under500, paid }

/// ponytail: category is inferred from copy until the API exposes a taxonomy field.
String? inferEventCategoryId(LocalEvent event) {
  final text = '${event.title} ${event.description ?? ''}'.toLowerCase();
  if (text.contains('mic') ||
      text.contains('music') ||
      text.contains('acoustic') ||
      text.contains('concert')) {
    return 'music';
  }
  if (text.contains('comedy') ||
      text.contains('stand-up') ||
      text.contains('standup') ||
      text.contains('laugh')) {
    return 'comedy';
  }
  if (text.contains('trek') ||
      text.contains('adventure') ||
      text.contains('trail') ||
      text.contains('hike')) {
    return 'adventure';
  }
  if (text.contains('workshop') ||
      text.contains('pottery') ||
      text.contains('class')) {
    return 'workshops';
  }
  if (text.contains('cricket') ||
      text.contains('sport') ||
      text.contains('turf') ||
      text.contains('football')) {
    return 'sports';
  }
  if (text.contains('movie') || text.contains('film')) {
    return 'music';
  }
  return null;
}

bool matchesEventCategory(LocalEvent event, EventDiscoveryCategory category) {
  if (category == EventDiscoveryCategory.all) return true;
  final id = inferEventCategoryId(event);
  return id == category.name;
}

/// An event stays listed until it ends, or until the end of its start day.
bool isUpcomingEvent(LocalEvent event) {
  final start = event.startsAt.toLocal();
  final end =
      event.endsAt?.toLocal() ??
      DateTime(start.year, start.month, start.day + 1);
  return end.isAfter(DateTime.now());
}

bool matchesDateFilter(LocalEvent event, EventsDateFilter filter) {
  if (filter == EventsDateFilter.any) return true;
  final local = event.startsAt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  if (filter == EventsDateFilter.today) {
    final day = DateTime(local.year, local.month, local.day);
    return day == today;
  }
  final weekEnd = today.add(const Duration(days: 7));
  return !local.isBefore(now) && local.isBefore(weekEnd);
}

bool matchesPriceFilter(LocalEvent event, EventsPriceFilter filter) {
  final minor = event.ticketPriceMinor ?? event.unitPriceMinor;
  return switch (filter) {
    EventsPriceFilter.any => true,
    EventsPriceFilter.free => minor <= 0,
    EventsPriceFilter.under500 => minor > 0 && minor <= 50000,
    EventsPriceFilter.paid => minor > 0,
  };
}

({String label, String tone}) eventBadge(LocalEvent event) {
  final local = event.startsAt.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final eventDay = DateTime(local.year, local.month, local.day);
  if (event.status == 'CANCELLED') {
    return (label: 'Cancelled', tone: 'muted');
  }
  if (eventDay == today) {
    return (label: 'Today', tone: 'success');
  }
  if (event.ticketPriceMinor == 0) {
    return (label: 'Free', tone: 'success');
  }
  if (local.difference(now).inDays < 7) {
    return (label: 'This week', tone: 'warning');
  }
  return (label: event.statusLabel, tone: 'primary');
}

String formatEventDateTime(DateTime date) {
  const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} · $hour:$minute $suffix';
}
