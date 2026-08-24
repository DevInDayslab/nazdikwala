import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/device_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_provider.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/auth/services/otp_service.dart';
import 'features/home/presentation/vendor_shell_screen.dart';
import 'features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'features/onboarding/data/shop_location_local_store.dart';
import 'features/onboarding/presentation/shop_setup_screen.dart';
import 'features/vendor/application/vendor_profile_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DeviceConfig.load();
  if (DeviceConfig.isMsg91Configured) {
    OtpService.initializeWidget();
  }
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const VendorApp(),
    ),
  );
}

class VendorApp extends ConsumerWidget {
  const VendorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(authSessionProvider);
    final vendorAsync = ref.watch(myVendorProvider);

    return MaterialApp(
      title: 'Nazdikwala Vendor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: sessionAsync.when(
        loading: () => const _SplashGate(),
        error: (_, _) => const AuthScreen(),
        data: (session) {
          if (session == null) {
            return const AuthScreen();
          }
          return vendorAsync.when(
            loading: () => const _SplashGate(),
            error: (_, _) => const ShopSetupScreen(),
            data: (vendor) {
              if (vendor == null) {
                return const ShopSetupScreen();
              }
              final shopName = vendor.name;
              return VendorShellScreen(
                shopName: shopName,
                initialTab: VendorNavItem.store,
              );
            },
          );
        },
      ),
    );
  }
}

class _SplashGate extends StatelessWidget {
  const _SplashGate();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
