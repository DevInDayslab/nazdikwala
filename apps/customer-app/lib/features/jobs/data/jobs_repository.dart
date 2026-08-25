import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

class JobsRepository {
  JobsRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<void> applyToJob(String jobId, {String? message}) async {
    await _apiClient.postJson(
      '/v1/jobs/$jobId/applications',
      body: {if (message != null) 'message': message},
    );
  }
}

final jobsRepositoryProvider = Provider<JobsRepository>((ref) {
  return JobsRepository(ref.watch(apiClientProvider));
});
