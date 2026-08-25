import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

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
}

final tableBookingRepositoryProvider = Provider<TableBookingRepository>((ref) {
  return TableBookingRepository(ref.watch(apiClientProvider));
});
