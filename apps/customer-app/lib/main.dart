import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_messenger.dart';
import 'core/config/device_config.dart';
import 'core/firebase/firebase_config.dart';
import 'core/routing/app_router.dart';
import 'core/storage/local_preferences.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/services/otp_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeviceConfig.load();
  await FirebaseConfig.load();
  if (DeviceConfig.isMsg91Configured) {
    OtpService.initializeWidget();
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: CustomerApp(prefs: prefs),
    ),
  );
}

class CustomerApp extends StatelessWidget {
  CustomerApp({super.key, required SharedPreferences prefs})
      : _router = createAppRouter(prefs: prefs);

  final GoRouter _router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Nazdikwala',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: scaffoldMessengerKey,
      routerConfig: _router,
    );
  }
}
