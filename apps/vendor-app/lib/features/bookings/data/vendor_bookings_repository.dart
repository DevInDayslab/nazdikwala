import '../../../core/network/api_client.dart';

class VendorBookingsRepository {
  VendorBookingsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Map<String, dynamic>>> listTableBookings() async {
    final body = await _apiClient.getJson('/v1/vendors/me/table-bookings');
    final data = body['data'] as List<dynamic>? ?? [];
    return data.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> listServiceBookings() async {
    final body = await _apiClient.getJson('/v1/vendors/me/service-bookings');
    final data = body['data'] as List<dynamic>? ?? [];
    return data.cast<Map<String, dynamic>>();
  }

  Future<void> updateTableBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    await _apiClient.patchJson(
      '/v1/vendors/me/table-bookings/$bookingId/status',
      body: {'status': status},
    );
  }

  Future<void> updateServiceBookingStatus({
    required String bookingId,
    required String status,
  }) async {
    await _apiClient.patchJson(
      '/v1/vendors/me/service-bookings/$bookingId/status',
      body: {'status': status},
    );
  }
}
