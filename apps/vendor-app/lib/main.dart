import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/device_config.dart';
import 'core/network/api_client.dart';
import 'core/storage/local_preferences.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/application/auth_provider.dart';
import 'features/auth/data/device_registration.dart';
import 'features/auth/services/otp_service.dart';
import 'features/notifications/data/fcm_runtime.dart';
import 'vendor_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeviceConfig.load();
  await FcmRuntime.initialize();
  if (DeviceConfig.isMsg91Configured) {
    OtpService.initializeWidget();
  }
  final prefs = await SharedPreferences.getInstance();
  final tokens = TokenStorage(prefs);
  await tokens.hydrate();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        tokenStorageProvider.overrideWithValue(tokens),
        pushTokenProviderOverride.overrideWithValue(FcmRuntime.token),
      ],
      child: const PushSessionBinder(child: VendorApp()),
    ),
  );
}

class PushSessionBinder extends ConsumerWidget {
  const PushSessionBinder({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(authSessionProvider, (previous, next) {
      next.whenData((session) {
        if (session == null) return;
        FcmRuntime.bind(ref);
        unawaited(registerDeviceIfSignedIn(ref));
      });
    });
    return child;
  }
}
