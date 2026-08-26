import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'booking_models.dart';

class ServiceBookingRepository {
  ServiceBookingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> createBooking({
    required String serviceId,
    required String bookingDate,
    required String bookingTime,
    String? notes,
  }) async {
    await _apiClient.postJson(
      '/v1/service-bookings',
      body: {
        'serviceId': serviceId,
        'bookingDate': bookingDate,
        'bookingTime': bookingTime,
        if (notes != null) 'notes': notes,
      },
    );
  }

  Future<List<ServiceBooking>> listBookings() async {
    final body = await _apiClient.getJson('/v1/service-bookings');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => ServiceBooking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> cancelBooking(String bookingId) async {
    await _apiClient.patchJson(
      '/v1/service-bookings/$bookingId/status',
      body: {'status': 'CANCELLED'},
    );
  }
}

final serviceBookingRepositoryProvider = Provider<ServiceBookingRepository>((ref) {
  return ServiceBookingRepository(ref.watch(apiClientProvider));
});
