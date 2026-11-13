import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/account_disabled.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/api_offline_banner.dart';
import 'core/widgets/app_logo.dart';
import 'features/auth/application/auth_provider.dart';
import 'features/auth/presentation/auth_screen.dart';
import 'features/notifications/data/push_navigator.dart';
import 'features/onboarding/presentation/shop_setup_screen.dart';
import 'features/vendor/application/vendor_home.dart';
import 'features/vendor/application/vendor_profile_provider.dart';
import 'features/vendor/domain/vendor_profile.dart';
import 'features/vendor/data/vendor_profile_local_store.dart';

class VendorApp extends ConsumerWidget {
  const VendorApp({super.key});

  Widget _resolveVendorHome(
    WidgetRef ref,
    AsyncValue<VendorProfile?> vendorAsync,
  ) {
    return vendorAsync.when(
      loading: () {
        final cached = ref.read(vendorProfileLocalStoreProvider).loadProfile();
        if (cached != null) {
          return vendorHomeFor(cached);
        }
        return const _SplashGate();
      },
      error: (_, _) {
        final cached = ref.read(vendorProfileLocalStoreProvider).loadProfile();
        if (cached != null) {
          return vendorHomeFor(cached);
        }
        return const ShopSetupScreen();
      },
      data: (vendor) {
        if (vendor != null) {
          return vendorHomeFor(vendor);
        }
        final cached = ref.read(vendorProfileLocalStoreProvider).loadProfile();
        if (cached != null) {
          return vendorHomeFor(cached);
        }
        return const ShopSetupScreen();
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionAsync = ref.watch(authSessionProvider);
    final vendorAsync = ref.watch(myVendorProvider);

    return MaterialApp(
      title: 'Nazdikwala Vendor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      navigatorKey: vendorNavigatorKey,
      builder: (context, child) {
        return ApiOfflineBannerHost(child: child ?? const SizedBox.shrink());
      },
      home: sessionAsync.when(
        loading: () => const _SplashGate(),
        error: (error, _) {
          if (isAccountDisabledError(error)) {
            final message = error is ApiException ? error.message : null;
            return AccountDisabledScreen(message: message);
          }
          return const AuthScreen();
        },
        data: (session) {
          if (session == null) {
            return const AuthScreen();
          }
          return _resolveVendorHome(ref, vendorAsync);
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
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLogo(fontSize: 32, walaColor: AppColors.vendorDark),
            SizedBox(height: 8),
            Text(
              'Vendor Partner',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                letterSpacing: 0.3,
              ),
            ),
            SizedBox(height: 40),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
