class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.phone,
    this.name,
  });

  final String accessToken;
  final String refreshToken;
  final String userId;
  final String phone;
  final String? name;
}
