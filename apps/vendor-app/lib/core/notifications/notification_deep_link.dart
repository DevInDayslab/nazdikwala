import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';

abstract final class NotificationDeepLink {
  static Map<String, String> fromRemoteMessage(RemoteMessage message) {
    return message.data.map(
      (key, value) => MapEntry(key, value?.toString() ?? ''),
    );
  }

  static String encodePayload(Map<String, String> payload) {
    return jsonEncode(payload);
  }

  static Map<String, String> decodePayload(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is! Map) return {};
      return decoded.map(
        (key, value) => MapEntry('$key', '$value'),
      );
    } on FormatException {
      return {};
    }
  }

  static String? orderIdFromPayload(Map<String, String> payload) {
    final orderId = payload['orderId'];
    if (orderId == null || orderId.isEmpty) return null;
    return orderId;
  }
}
