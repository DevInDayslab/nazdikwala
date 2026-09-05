import '../domain/auth_session.dart';

abstract class AuthRepository {
  Future<void> requestVendorOtp(String phone);

  Future<void> checkVendorPhoneAvailability(String phone);

  Future<AuthSession> verifyVendorOtp({
    required String phone,
    required String otp,
  });

  Future<AuthSession> loginWithMsg91Token({
    required String phone,
    required String accessToken,
  });

  Future<void> logout();
}
