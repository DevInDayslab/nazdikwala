import '../domain/auth_session.dart';

abstract class AuthRepository {
  Future<AuthSession> loginWithMsg91Token({
    required String phone,
    required String accessToken,
  });

  Future<AuthSession> loginWithGoogle({
    required String idToken,
    String? phone,
  });

  Future<AuthSession> loginWithApple({
    required String idToken,
    String? phone,
    String? name,
    String? email,
  });

  Future<void> requestOtp(String phone);

  Future<void> checkPhoneAvailability(String phone);

  Future<AuthSession> verifyOtp({
    required String phone,
    required String otp,
    String? name,
  });

  Future<void> logout();
}
