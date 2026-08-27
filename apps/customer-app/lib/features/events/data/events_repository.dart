import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class LocalEvent {
  const LocalEvent({
    required this.id,
    required this.title,
    required this.venueName,
    required this.startsAt,
    this.description,
    this.imageUrl,
    this.ticketPriceMinor,
    this.city,
    this.status,
    this.address,
    this.endsAt,
  });

  final String id;
  final String title;
  final String venueName;
  final DateTime startsAt;
  final String? description;
  final String? imageUrl;
  final int? ticketPriceMinor;
  final String? city;
  final String? status;
  final String? address;
  final DateTime? endsAt;

  factory LocalEvent.fromJson(Map<String, dynamic> json) {
    return LocalEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      venueName: json['venueName'] as String? ?? 'Local venue',
      startsAt: DateTime.parse(json['startsAt'] as String),
      description: json['description'] as String?,
      imageUrl: json['imageUrl'] as String?,
      ticketPriceMinor: (json['ticketPriceMinor'] as num?)?.toInt(),
      city: json['city'] as String?,
      status: json['status'] as String?,
      address: json['address'] as String?,
      endsAt: json['endsAt'] == null
          ? null
          : DateTime.tryParse(json['endsAt'] as String),
    );
  }

  String get statusLabel {
    return switch (status) {
      'PUBLISHED' => 'Upcoming',
      'CANCELLED' => 'Cancelled',
      'COMPLETED' => 'Ended',
      'DRAFT' => 'Draft',
      _ => status ?? 'Event',
    };
  }
}

class EventsRepository {
  EventsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<LocalEvent>> listEvents({int limit = 50}) async {
    final body = await _apiClient.getJson(
      '/v1/events',
      queryParameters: {'limit': limit},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => LocalEvent.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<LocalEvent> getEvent(String eventId) async {
    final body = await _apiClient.getJson('/v1/events/$eventId');
    return LocalEvent.fromJson(body);
  }
}

final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(ref.watch(apiClientProvider));
});
