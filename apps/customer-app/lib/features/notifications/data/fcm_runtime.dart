import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_router.dart';
import '../../auth/data/device_registration.dart';
import '../../messages/application/messages_provider.dart';
import 'notifications_repository.dart';
import 'push_message_router.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

/// Initializes Firebase Messaging when google-services / Firebase options exist.
///
/// Missing Firebase project files are expected in local checkouts; this must
/// not crash the app.
abstract final class FcmRuntime {
  static bool _bound = false;
  static StreamSubscription<String>? _refreshSub;
  static StreamSubscription<RemoteMessage>? _foregroundSub;
  static StreamSubscription<RemoteMessage>? _openedSub;

  static Future<void> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (_) {
      return;
    }
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (_) {}
  }

  static Future<String?> token() async {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseMessaging.instance.getToken();
    } catch (_) {
      return null;
    }
  }

  static void bind(WidgetRef ref) {
    if (_bound) return;
    try {
      if (Firebase.apps.isEmpty) return;
      _bound = true;

      _refreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((_) {
        unawaited(registerDeviceIfSignedIn(ref));
      });
      _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
        ref.invalidate(notificationInboxProvider);
        final type = message.data['type']?.toString();
        if (type == 'customer_message' || type == 'p2p_message') {
          unawaited(ref.read(messagesProvider.notifier).refresh());
        }
      });
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _open(message);
      });
      unawaited(
        FirebaseMessaging.instance.getInitialMessage().then((message) {
          if (message != null) _open(message);
        }),
      );
    } catch (_) {}
  }

  static void _open(RemoteMessage message) {
    final data = message.data.map((key, value) => MapEntry(key, '$value'));
    final context = rootNavigatorKey.currentContext;
    if (context == null) return;
    context.go(PushMessageRouter.routeForData(data));
  }
}
