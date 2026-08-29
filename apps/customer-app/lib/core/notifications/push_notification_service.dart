import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config/app_config.dart';
import '../firebase/firebase_options.dart';
import 'notification_deep_link.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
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
    if (!granted && !kIsWeb) {
      _initialized = true;
      return false;
    }

    _currentToken = await FirebaseMessaging.instance.getToken();
    FirebaseMessaging.instance.onTokenRefresh.listen((token) {
      _currentToken = token;
    });

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onTap(NotificationDeepLink.fromRemoteMessage(message));
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      onTap(NotificationDeepLink.fromRemoteMessage(initialMessage));
    }

    _initialized = true;
    return _currentToken != null;
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (!AppConfig.useApi) return;

    final notification = message.notification;
    final title = notification?.title ?? message.data['title'] as String?;
    final body = notification?.body ?? message.data['body'] as String?;
    if (title == null || body == null) return;

    final payload = NotificationDeepLink.encodePayload(
      NotificationDeepLink.fromRemoteMessage(message),
    );

    const androidDetails = AndroidNotificationDetails(
      'nazdikwala_default',
      'Nazdikwala',
      channelDescription: 'Order updates, delivery alerts, and announcements',
      importance: Importance.high,
      priority: Priority.high,
    );

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  Future<void> clearTokenRegistration() async {
    _currentToken = null;
    if (!DefaultFirebaseOptions.isConfigured) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {
      // Ignore when Firebase is unavailable.
    }
  }
}
