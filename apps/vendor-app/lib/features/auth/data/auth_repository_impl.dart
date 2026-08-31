import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._apiClient, this._tokenStorage);

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  @override
  Future<void> requestVendorOtp(String phone) async {
    await _apiClient.postJson(
      '/v1/auth/vendor/otp/request',
      body: {'phone': phone},
    );
  }

  @override
  Future<void> checkVendorPhoneAvailability(String phone) async {
    final body = await _apiClient.postJson(
      '/v1/auth/vendor/phone/check',
      body: {'phone': phone},
    );
    final allowed = body['allowed'] as bool? ?? false;
    if (!allowed) {
      final message = body['message'] as String? ??
          'Mobile number already registered';
      throw ApiException(message, statusCode: 409);
    }
  }

  @override
  Future<AuthSession> verifyVendorOtp({
    required String phone,
    required String otp,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/vendor/otp/verify',
      body: {
        'phone': phone,
        'otp': otp,
      },
    );
    return _sessionFromAuthResponse(body, fallbackPhone: phone);
  }

  @override
  Future<AuthSession> loginWithMsg91Token({
    required String phone,
    required String accessToken,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/vendor/login',
      body: {
        'phone': phone,
        'access_token': accessToken,
      },
    );
    return _sessionFromAuthResponse(body, fallbackPhone: phone);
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

  Future<AuthSession> _sessionFromAuthResponse(
    Map<String, dynamic> body, {
    required String fallbackPhone,
  }) async {
    final sessionAccessToken = body['accessToken'] as String? ?? '';
    final refreshToken = body['refreshToken'] as String? ?? '';
    await _tokenStorage.saveTokens(
      accessToken: sessionAccessToken,
      refreshToken: refreshToken,
    );

    final user = body['user'] as Map<String, dynamic>? ?? {};
    return AuthSession(
      accessToken: sessionAccessToken,
      refreshToken: refreshToken,
      userId: user['id'] as String? ?? '',
      phone: user['phone'] as String? ?? fallbackPhone,
      name: user['name'] as String?,
    );
  }
}
