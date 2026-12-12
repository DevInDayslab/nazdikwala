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
    this.latitude,
    this.longitude,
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
  final double? latitude;
  final double? longitude;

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
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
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

  int get unitPriceMinor => ticketPriceMinor ?? 10000;

  String get priceLabel => '₹${(unitPriceMinor / 100).round()}';
}

class EventTicket {
  const EventTicket({
    required this.id,
    required this.eventId,
    required this.ticketCode,
    required this.status,
    required this.quantity,
    required this.amountMinor,
    this.purchaseId,
    this.qrPayload,
    this.eventTitle,
    this.venueName,
  });

  factory EventTicket.fromJson(Map<String, dynamic> json) {
    return EventTicket(
      id: json['id'] as String,
      eventId: json['eventId'] as String,
      ticketCode: json['ticketCode'] as String,
      status: json['status'] as String,
      quantity: json['quantity'] as int? ?? 1,
      amountMinor: json['amountMinor'] as int? ?? 0,
      purchaseId: json['purchaseId'] as String?,
      qrPayload: json['qrPayload'] as String?,
      eventTitle: json['eventTitle'] as String?,
      venueName: json['venueName'] as String?,
    );
  }

  final String id;
  final String eventId;
  final String ticketCode;
  final String status;
  final int quantity;
  final int amountMinor;
  final String? purchaseId;
  final String? qrPayload;
  final String? eventTitle;
  final String? venueName;
}

class EventTicketSession {
  const EventTicketSession({
    required this.tickets,
    required this.ticket,
    required this.amountMinor,
    required this.captured,
    required this.keyId,
    this.razorpayOrderId,
  });

  factory EventTicketSession.fromJson(Map<String, dynamic> json) {
    final ticketsJson =
        json['tickets'] as List<dynamic>? ??
        (json['ticket'] is Map ? [json['ticket']] : <dynamic>[]);
    final tickets = ticketsJson
        .map((item) => EventTicket.fromJson(item as Map<String, dynamic>))
        .toList();
    return EventTicketSession(
      tickets: tickets,
      ticket: tickets.isEmpty
          ? EventTicket.fromJson(json['ticket'] as Map<String, dynamic>)
          : tickets.first,
      amountMinor: json['amountMinor'] as int? ?? 0,
      captured: json['captured'] as bool? ?? false,
      keyId: json['keyId'] as String? ?? '',
      razorpayOrderId: json['razorpayOrderId'] as String?,
    );
  }

  final List<EventTicket> tickets;
  final EventTicket ticket;
  final int amountMinor;
  final bool captured;
  final String keyId;
  final String? razorpayOrderId;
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

  Future<EventTicketSession> purchaseTickets(
    String eventId, {
    int quantity = 1,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/events/$eventId/tickets',
      body: {'quantity': quantity},
    );
    return EventTicketSession.fromJson(body);
  }

  Future<EventTicket> getTicket(String ticketId) async {
    final body = await _apiClient.getJson('/v1/me/tickets/$ticketId');
    return EventTicket.fromJson(body);
  }

  Future<EventTicket> verifyPurchase({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/me/tickets/verify',
      body: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    if (body['ticket'] is Map<String, dynamic>) {
      return EventTicket.fromJson(body['ticket'] as Map<String, dynamic>);
    }
    final tickets = body['tickets'] as List<dynamic>? ?? [];
    return EventTicket.fromJson(tickets.first as Map<String, dynamic>);
  }

  Future<List<EventTicket>> listMyTickets() async {
    final body = await _apiClient.getJson('/v1/me/tickets');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => EventTicket.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

final eventsRepositoryProvider = Provider<EventsRepository>((ref) {
  return EventsRepository(ref.watch(apiClientProvider));
});
