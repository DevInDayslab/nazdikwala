import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../orders/data/orders_local_store.dart';
import '../../profile/data/profile_photo_local_store.dart';
import '../../profile/data/wallet_local_store.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(
    this._apiClient,
    this._tokenStorage, {
    WalletLocalStore? walletLocalStore,
    OrdersLocalStore? ordersLocalStore,
    ProfilePhotoLocalStore? profilePhotoLocalStore,
  })  : _walletLocalStore = walletLocalStore,
        _ordersLocalStore = ordersLocalStore,
        _profilePhotoLocalStore = profilePhotoLocalStore;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final WalletLocalStore? _walletLocalStore;
  final OrdersLocalStore? _ordersLocalStore;
  final ProfilePhotoLocalStore? _profilePhotoLocalStore;

  @override
  Future<AuthSession> loginWithMsg91Token({
    required String phone,
    required String accessToken,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/login',
      body: {
        'phone': phone,
        'access_token': accessToken,
      },
    );

    return _sessionFromAuthResponse(body, fallbackPhone: phone);
  }

  @override
  Future<AuthSession> loginWithGoogle({
    required String idToken,
    String? phone,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/google',
      body: {
        'idToken': idToken,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      },
    );

    return _sessionFromAuthResponse(body, fallbackPhone: phone ?? '');
  }

  @override
  Future<AuthSession> loginWithApple({
    required String idToken,
    String? phone,
    String? name,
    String? email,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/auth/apple',
      body: {
        'idToken': idToken,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (name != null && name.isNotEmpty) 'name': name,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );

    return _sessionFromAuthResponse(body, fallbackPhone: phone ?? '');
  }

  @override
  Future<void> requestOtp(String phone) async {
    await _apiClient.postJson(
      '/v1/auth/otp/request',
      body: {'phone': phone},
    );
  }

  @override
  Future<void> checkPhoneAvailability(String phone) async {
    final body = await _apiClient.postJson(
      '/v1/auth/phone/check',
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
        if (name != null && name.isNotEmpty) 'name': name,
      },
    );

    return _sessionFromAuthResponse(body, fallbackPhone: phone);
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
    final userId = user['id'] as String? ?? '';
    await _walletLocalStore?.prepareSessionUser(userId);
    await _ordersLocalStore?.prepareSessionUser(userId);
    await _profilePhotoLocalStore?.prepareSessionUser(userId);
    return AuthSession(
      accessToken: sessionAccessToken,
      refreshToken: refreshToken,
      userId: userId,
      phone: user['phone'] as String? ?? fallbackPhone,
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
    await _walletLocalStore?.clear();
    await _ordersLocalStore?.clear();
    await _profilePhotoLocalStore?.clear();
  }
}
