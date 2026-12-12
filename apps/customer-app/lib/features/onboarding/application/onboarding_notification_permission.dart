import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:permission_handler/permission_handler.dart';

import '../../../core/firebase/firebase_config.dart';
import '../../../core/firebase/firebase_options.dart';
import '../../../core/location/location_service.dart';

Future<void> _ensureFirebaseForMessaging() async {
  try {
    await FirebaseConfig.load();
    if (!DefaultFirebaseOptions.isConfigured) return;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on Object {
    // Bad or mismatched firebase.json must not take down onboarding.
  }
}

bool _messagingPermissionGranted(NotificationSettings settings) {
  final status = settings.authorizationStatus;
  return status == AuthorizationStatus.authorized ||
      status == AuthorizationStatus.provisional;
}

Future<bool> onboardingNotificationPermissionAllowed() async {
  try {
    if (!kIsWeb && Platform.isIOS) {
      // Do not call Firebase.initializeApp during routing (e.g. after name step);
      // defer init to the notifications screen request path.
      if (Firebase.apps.isEmpty) return false;
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      return _messagingPermissionGranted(settings);
    }
    return LocationService.isPermissionUsable(
      await Permission.notification.status,
    );
  } on Object {
    return false;
  }
}

Future<bool> requestOnboardingNotificationPermission() async {
  try {
    if (!kIsWeb && Platform.isIOS) {
      await _ensureFirebaseForMessaging();
      if (Firebase.apps.isEmpty) return false;
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return _messagingPermissionGranted(settings);
    }
    final status = await Permission.notification.request();
    return LocationService.isPermissionUsable(status);
  } on Object {
    return false;
  }
}
