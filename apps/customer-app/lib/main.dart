import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_messenger.dart';
import 'core/auth/access_token_lifetime.dart';
import 'core/config/app_config.dart';
import 'core/config/device_config.dart';
import 'core/routing/app_router.dart';
import 'core/network/api_client.dart';
import 'core/storage/local_preferences.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/api_offline_banner.dart';
import 'features/ads/application/ad_provider.dart';
import 'features/auth/data/device_registration.dart';
import 'features/auth/services/otp_service.dart';
import 'features/catalog/application/catalog_provider.dart';
import 'features/discovery/application/discovery_provider.dart';
import 'features/notifications/data/fcm_runtime.dart';
import 'features/onboarding/application/onboarding_provider.dart';
import 'features/home/application/home_promos_provider.dart';
import 'features/profile/application/profile_provider.dart';
import 'features/search/presentation/voice_search_sheet.dart';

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

class _CustomerAppState extends ConsumerState<CustomerApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Favourites, addresses and the rest of the account live on the server:
    // load them on launch and after sign-in, not only when Profile is opened.
    if (AppConfig.useApi) {
      ref.read(responseCacheProvider).revision.addListener(_showFreshData);
    }
    ref.listenManual(
      onboardingProvider.select((state) => state.isAuthenticated),
      (_, signedIn) {
        if (!signedIn) {
          if (AppConfig.useApi) {
            unawaited(ref.read(responseCacheProvider).clear());
          }
          return;
        }
        // Deferred: providers cannot be changed while widgets are building.
        unawaited(
          Future(() {
            if (mounted) ref.read(profileProvider.notifier).loadProfile();
          }),
        );
      },
      fireImmediately: true,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initDeferred());
      unawaited(VoiceSearchSheet.warmUp());
    });
  }

  /// A background refresh changed something: rebuild from the new cache. The
  /// screen keeps its current content while this happens.
  void _showFreshData() {
    ref.invalidate(discoveryResultProvider);
    ref.invalidate(discoveryCategoriesProvider);
    ref.invalidate(searchTabResultsProvider);
    ref.invalidate(searchTrendingProvider);
    ref.invalidate(vendorDetailProvider);
    ref.invalidate(vendorProductsProvider);
    ref.invalidate(vendorStorefrontProvider);
    ref.invalidate(vendorCatalogueProvider);
    ref.invalidate(vendorServicesCatalogueProvider);
    ref.invalidate(vendorShopCatalogueProvider);
    ref.invalidate(productDetailProvider);
    ref.invalidate(homeAdPlacementsProvider);
    ref.invalidate(homePromosProvider);
    ref.invalidate(searchAdPlacementsProvider);
    ref.invalidate(categoryAdPlacementsProvider);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshSessionIfNeeded());
    }
  }

  Future<void> _refreshSessionIfNeeded() async {
    if (!AppConfig.useApi || !mounted) return;
    final storage = ref.read(tokenStorageProvider);
    final accessToken = await storage.getAccessToken();
    final refreshToken = await storage.getRefreshToken();
    if (!accessTokenNeedsRefresh(accessToken) ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return;
    }
    await ref.read(apiClientProvider).refreshSession();
  }

  Future<void> _initDeferred() async {
    await FcmRuntime.initialize();
    if (mounted) FcmRuntime.bind(ref);
    await _refreshSessionIfNeeded();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Gloxal',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      scaffoldMessengerKey: scaffoldMessengerKey,
      routerConfig: widget._router,
      builder: (context, child) {
        // Dark status bar icons by default; screens with a dark header
        // override this with their own region.
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark,
          child: ApiOfflineBannerHost(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
