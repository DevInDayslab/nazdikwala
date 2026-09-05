import 'dart:convert';

class NotificationDeepLink {
  const NotificationDeepLink._();

  static Map<String, String> fromRemoteMessageData(Map<String, dynamic>? data) {
    if (data == null || data.isEmpty) {
      return const {};
    }
    return data.map((key, value) => MapEntry(key, value?.toString() ?? ''));
  }

  static String encodePayload(Map<String, String> payload) {
    return jsonEncode(payload);
  }

  static Map<String, String> decodePayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) {
        return const {};
      }
      return decoded.map(
        (key, value) => MapEntry(key.toString(), value?.toString() ?? ''),
      );
    } on FormatException {
      return const {};
    }
  }
}
