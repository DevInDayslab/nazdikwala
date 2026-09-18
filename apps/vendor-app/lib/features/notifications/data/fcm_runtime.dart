import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../auth/data/device_registration.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../../core/notifications/vendor_push_navigation.dart';
import 'push_message_router.dart';
import 'push_navigator.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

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
    await Permission.notification.request();
    await FirebaseMessaging.instance.requestPermission();
    await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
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
        final data = message.data.map((key, value) => MapEntry(key, '$value'));
        VendorPushNavigation.onForeground?.call(data);
      });
      _openedSub = FirebaseMessaging.onMessageOpenedApp.listen(_open);
      unawaited(
        FirebaseMessaging.instance.getInitialMessage().then((message) {
          if (message != null) _open(message);
        }),
      );
    } catch (_) {}
  }

  static void _open(RemoteMessage message) {
    final data = message.data.map((key, value) => MapEntry(key, '$value'));
    final nav = vendorNavigatorKey.currentState;
    if (nav == null) return;
    if (VendorPushMessageRouter.orderIdFromData(data) != null) {
      nav.push(MaterialPageRoute<void>(builder: (_) => const OrdersScreen()));
    }
  }
}
