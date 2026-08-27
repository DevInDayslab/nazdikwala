import '../../../core/network/api_client.dart';

class VendorJobsRepository {
  VendorJobsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> createJob({
    required String title,
    String? description,
    String? employmentType,
    int? salaryMinMinor,
    int? salaryMaxMinor,
    String? location,
  }) async {
    return _apiClient.postJson(
      '/v1/vendors/me/jobs',
      body: {
        'title': title,
        if (description != null) 'description': description,
        if (employmentType != null) 'employmentType': employmentType,
        if (salaryMinMinor != null) 'salaryMinMinor': salaryMinMinor,
        if (salaryMaxMinor != null) 'salaryMaxMinor': salaryMaxMinor,
        if (location != null) 'location': location,
      },
    );
  }

  Future<List<Map<String, dynamic>>> listJobs() async {
    final body = await _apiClient.getJson('/v1/vendors/me/jobs');
    final data = body['data'] as List<dynamic>? ?? [];
    return data.cast<Map<String, dynamic>>();
  }

  Future<List<Map<String, dynamic>>> listJobApplications(String jobId) async {
    final body = await _apiClient.getJson('/v1/vendors/me/jobs/$jobId/applications');
    final data = body['data'] as List<dynamic>? ?? [];
    return data.cast<Map<String, dynamic>>();
  }

  Future<void> updateJobApplicationStatus({
    required String jobId,
    required String applicationId,
    required String status,
  }) async {
    await _apiClient.patchJson(
      '/v1/vendors/me/jobs/$jobId/applications/$applicationId/status',
      body: {'status': status},
    );
  }
}
