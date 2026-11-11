import '../../../core/network/api_client.dart';
import '../../store/domain/operating_hours.dart';
import '../domain/vendor_profile.dart';

class VendorRepositoryImpl {
  VendorRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Future<VendorProfile> getMyVendor() async {
    final body = await _apiClient.getJson('/v1/vendors/me');
    return VendorProfile.fromJson(body);
  }

  Future<VendorProfile?> tryGetMyVendor() async {
    try {
      return await getMyVendor();
    } catch (_) {
      return null;
    }
  }

  Future<VendorProfile> updateProfile(Map<String, dynamic> body) async {
    final response = await _apiClient.patchJson('/v1/vendors/me', body: body);
    return VendorProfile.fromJson(response);
  }

  Future<VendorProfile> updateStatus({
    required String operationalStatus,
  }) async {
    final response = await _apiClient.patchJson(
      '/v1/vendors/me/status',
      body: {
        'operationalStatus': operationalStatus,
      },
    );
    return VendorProfile.fromJson(response);
  }

  Future<VendorProfile> updateOperatingHours(OperatingHoursConfig config) async {
    final response = await _apiClient.putJson(
      '/v1/vendors/me/operating-hours',
      body: {
        'operatingHours': VendorProfile.fromOperatingHoursConfig(config)
            .map((e) => e.toJson())
            .toList(),
      },
    );
    return VendorProfile.fromJson(response);
  }

  Future<VendorProfile> updatePaymentProfile(Map<String, dynamic> body) async {
    await _apiClient.patchJson(
      '/v1/vendors/me/payment-profile',
      body: body,
    );
    return getMyVendor();
  }

  Future<void> deleteAccount() async {
    await _apiClient.deleteJson('/v1/vendors/me');
  }
}
