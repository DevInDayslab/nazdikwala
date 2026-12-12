import 'dart:convert';

class BillingBabaPairingMaterial {
  const BillingBabaPairingMaterial({
    this.linkChallengeId,
    this.challengeCode,
  });

  final String? linkChallengeId;
  final String? challengeCode;

  bool get isValidForPreview =>
      (challengeCode != null && challengeCode!.length == 6) ||
      (linkChallengeId != null &&
          linkChallengeId!.isNotEmpty &&
          challengeCode != null &&
          challengeCode!.length == 6);

  /// Parses v5.3 structured QR (`billingbaba://pairing/v1/{base64url}`) and
  /// legacy deep links (deprecated; no new challenges should use query `code=`).
  static BillingBabaPairingMaterial? parseQrPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    const v1Prefix = 'billingbaba://pairing/v1/';
    if (trimmed.startsWith(v1Prefix)) {
      final token = trimmed
          .substring(v1Prefix.length)
          .split(RegExp(r'[?#]'))
          .first;
      if (token.isEmpty) return null;
      try {
        final json = jsonDecode(utf8.decode(base64Url.decode(token)))
            as Map<String, dynamic>;
        final id = json['c'] as String?;
        final code = json['p'] as String?;
        if (code != null && RegExp(r'^\d{6}$').hasMatch(code)) {
          return BillingBabaPairingMaterial(
            linkChallengeId: id,
            challengeCode: code,
          );
        }
      } on Object {
        return null;
      }
    }

    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.scheme == 'billingbaba') {
      String? id;
      final hostId = RegExp(
        r'^[0-9a-fA-F-]{36}$',
      ).hasMatch(uri.host)
          ? uri.host
          : null;
      final pathId = uri.pathSegments
          .where((s) => RegExp(r'^[0-9a-fA-F-]{36}$').hasMatch(s))
          .firstOrNull;
      id = hostId ?? pathId;
      final linkMatch = RegExp(
        r'billingbaba://integration-link/([0-9a-fA-F-]+)',
      ).firstMatch(trimmed);
      id ??= linkMatch?.group(1);
      final code = uri.queryParameters['code'];
      if (id != null || code != null) {
        return BillingBabaPairingMaterial(
          linkChallengeId: id,
          challengeCode: code,
        );
      }
    }

    final digits = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 6) {
      return BillingBabaPairingMaterial(challengeCode: digits);
    }

    return null;
  }
}
