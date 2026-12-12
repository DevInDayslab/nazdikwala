import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/events_mock_data.dart';
import '../data/events_repository.dart';

final localEventsProvider = FutureProvider<List<LocalEvent>>((ref) async {
  if (!AppConfig.useApi) {
    return EventsMockData.sampleEvents();
  }
  final events = await ref.watch(eventsRepositoryProvider).listEvents();
  if (events.isEmpty) {
    return EventsMockData.sampleEvents();
  }
  return events;
});

final localEventDetailProvider = FutureProvider.family<LocalEvent, String>((
  ref,
  eventId,
) async {
  return ref.watch(eventsRepositoryProvider).getEvent(eventId);
});

final myEventTicketsProvider = FutureProvider<List<EventTicket>>((ref) async {
  if (!AppConfig.useApi) {
    return const [];
  }
  return ref.watch(eventsRepositoryProvider).listMyTickets();
});

final myEventTicketDetailProvider = FutureProvider.family<EventTicket, String>((
  ref,
  ticketId,
) {
  return ref.watch(eventsRepositoryProvider).getTicket(ticketId);
});
