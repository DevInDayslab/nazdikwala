import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import 'booking_models.dart';

class TableBookingRepository {
  TableBookingRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> createBooking({
    required String vendorId,
    required String bookingDate,
    required String bookingTime,
    required int guestCount,
    int? estimatedAmountMinor,
    String? notes,
  }) async {
    await _apiClient.postJson(
      '/v1/table-bookings',
      body: {
        'vendorId': vendorId,
        'bookingDate': bookingDate,
        'bookingTime': bookingTime,
        'guestCount': guestCount,
        if (estimatedAmountMinor != null)
          'estimatedAmountMinor': estimatedAmountMinor,
        if (notes != null) 'notes': notes,
      },
    );
  }

  Future<List<TableBooking>> listBookings() async {
    final body = await _apiClient.getJson('/v1/table-bookings');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => TableBooking.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> cancelBooking(String bookingId) async {
    await _apiClient.patchJson(
      '/v1/table-bookings/$bookingId/status',
      body: {'status': 'CANCELLED'},
    );
  }
}

final tableBookingRepositoryProvider = Provider<TableBookingRepository>((ref) {
  return TableBookingRepository(ref.watch(apiClientProvider));
});
