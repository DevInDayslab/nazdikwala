import 'dart:convert';

/// Returns JWT `exp` claim as Unix seconds, or null if the token is not a JWT.
int? jwtExpiresAtEpochSeconds(String token) {
  final parts = token.split('.');
  if (parts.length < 2) return null;
  try {
    final normalized = base64Url.normalize(parts[1]);
    final decoded = utf8.decode(base64Url.decode(normalized));
    final map = jsonDecode(decoded);
    if (map is! Map<String, dynamic>) return null;
    final exp = map['exp'];
    if (exp is int) return exp;
    if (exp is num) return exp.toInt();
  } catch (_) {}
  return null;
}

/// True when [token] is missing, unparseable, or within [refreshLeadTime] of expiry.
bool accessTokenNeedsRefresh(
  String? token, {
  Duration refreshLeadTime = const Duration(minutes: 2),
}) {
  if (token == null || token.isEmpty) return true;
  final exp = jwtExpiresAtEpochSeconds(token);
  if (exp == null) return false;
  final expiresAt = DateTime.fromMillisecondsSinceEpoch(
    exp * 1000,
    isUtc: true,
  );
  final refreshAfter = expiresAt.subtract(refreshLeadTime);
  return DateTime.now().toUtc().isAfter(refreshAfter);
}
