import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._apiClient, this._tokenStorage);

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<void> requestOtp(String phone) async {
    await _apiClient.postJson('/v1/auth/otp/request', body: {'phone': phone});
  }

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String otp,
    String? name,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/otp/verify',
      body: {
        'phone': phone,
        'otp': otp,
        if (name != null) 'name': name,
      },
    );

    final accessToken = body['accessToken'] as String? ?? '';
    final refreshToken = body['refreshToken'] as String? ?? '';
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );

    final user = body['user'] as Map<String, dynamic>? ?? {};
    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      userId: user['id'] as String? ?? '',
      phone: user['phone'] as String? ?? phone,
      name: user['name'] as String?,
    );
  }

  @override
  Future<void> logout() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _apiClient.postJson(
          '/v1/auth/logout',
          body: {'refreshToken': refreshToken},
        );
      } catch (_) {
        // Clear local session even if remote logout fails.
      }
    }
    await _tokenStorage.clear();
  }
}
