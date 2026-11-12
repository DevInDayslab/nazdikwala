import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase/firebase_config.dart';
import '../firebase/firebase_options.dart';
import 'notification_deep_link.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await FirebaseConfig.load();
  if (!DefaultFirebaseOptions.isConfigured) return;
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;
  void Function(Map<String, String> payload)? onNotificationTap;

  String? get currentToken => _currentToken;

  Future<bool> initialize({
    required void Function(Map<String, String> payload) onTap,
  }) async {
    if (_initialized) return _currentToken != null;
    onNotificationTap = onTap;

    await FirebaseConfig.load();
    if (!DefaultFirebaseOptions.isConfigured) {
      return false;
    }

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null || payload.isEmpty) return;
        onTap(NotificationDeepLink.decodePayload(payload));
      },
    );

    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'nazdikwala_default',
        'Nazdikwala',
        description: 'Order updates, delivery alerts, and announcements',
        importance: Importance.high,
      );
      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }

    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    final granted =
        settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
    if (!granted && !kIsWeb && Platform.isAndroid) {
      // Android 13+ may still deliver data messages without alert permission.
    }

    _currentToken = await FirebaseMessaging.instance.getToken();
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      _currentToken = token;
    });

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onTap(NotificationDeepLink.fromRemoteMessageData(message.data));
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      onTap(NotificationDeepLink.fromRemoteMessageData(initialMessage.data));
    }

    _initialized = true;
    return _currentToken != null;
  }

  Future<void> showLocalBanner({
    required int id,
    required String title,
    required String body,
    required Map<String, String> payload,
  }) async {
    if (!_initialized) return;
    final encodedPayload = NotificationDeepLink.encodePayload(payload);
    await _localNotifications.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'nazdikwala_default',
          'Nazdikwala',
          channelDescription:
              'Order updates, delivery alerts, and announcements',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: encodedPayload,
    );
  }

  Future<void> clearTokenRegistration() async {
    await FirebaseConfig.load();
    if (!DefaultFirebaseOptions.isConfigured) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } on Object {
      // Ignore when Firebase is unavailable.
    }
    _currentToken = null;
    _initialized = false;
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final payload = NotificationDeepLink.encodePayload(
      NotificationDeepLink.fromRemoteMessageData(message.data),
    );

    await _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'nazdikwala_default',
          'Nazdikwala',
          channelDescription:
              'Order updates, delivery alerts, and announcements',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }
}
