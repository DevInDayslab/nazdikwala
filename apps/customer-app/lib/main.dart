import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_messenger.dart';
import 'core/config/device_config.dart';
import 'core/routing/app_router.dart';
import 'core/network/api_client.dart';
import 'core/storage/local_preferences.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/api_offline_banner.dart';
import 'features/auth/data/device_registration.dart';
import 'features/auth/services/otp_service.dart';
import 'features/notifications/data/fcm_runtime.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeviceConfig.load();
  OtpService.initializeWidget();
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
      child: CustomerApp(prefs: prefs, tokens: tokens),
    ),
  );
}

class CustomerApp extends ConsumerStatefulWidget {
  CustomerApp({
    super.key,
    required SharedPreferences prefs,
    required TokenStorage tokens,
  }) : _router = createAppRouter(prefs: prefs, tokens: tokens);

  final GoRouter _router;

  @override
  ConsumerState<CustomerApp> createState() => _CustomerAppState();
}

class _CustomerAppState extends ConsumerState<CustomerApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initDeferred());
    });
  }

  Future<void> _initDeferred() async {
    await FcmRuntime.initialize();
    if (mounted) FcmRuntime.bind(ref);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Nazdikwala',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: scaffoldMessengerKey,
      routerConfig: widget._router,
      builder: (context, child) {
        return ApiOfflineBannerHost(child: child ?? const SizedBox.shrink());
      },
    );
  }
}
