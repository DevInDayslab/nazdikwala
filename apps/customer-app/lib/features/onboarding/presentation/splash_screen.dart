import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/routing/routes.dart';
import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/onboarding_provider.dart';
import '../application/startup_routing.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../profile/application/profile_provider.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 700), _navigateNext);
    WidgetsBinding.instance.addPostFrameCallback((_) => _preloadHome());
  }

  /// Returning users: fetch the home feed while the splash is still showing.
  /// Same parameters as the home screen, so it reuses these results.
  void _preloadHome() {
    if (!mounted || !AppConfig.useApi) return;
    if (!hasUsableAuthSession(
      onboarding: ref.read(onboardingProvider),
      accessToken: ref.read(tokenStorageProvider).accessTokenOrNull,
    )) {
      return;
    }
    final params = homeDiscoveryParams.copyWith(
      radiusMeters: clientDiscoveryRadius(
        isPremium: ref.read(isPremiumProvider),
        premiumRadiusMeters: ref.read(premiumRadiusMetersProvider),
      ),
    );
    ref.read(discoveryResultProvider(params).future).ignore();
    ref.read(discoveryCategoriesProvider(null).future).ignore();
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;

    final accessToken = ref.read(tokenStorageProvider).accessTokenOrNull;
    final onboarding = ref.read(onboardingProvider);
    final hasSession = hasUsableAuthSession(
      onboarding: onboarding,
      accessToken: accessToken,
    );

    // Previous mock/local runs may have left onboarding marked complete without
    // a real auth token. Always prefer the session when USE_API is enabled.
    if (AppConfig.useApi && !hasSession) {
      if (onboarding.isAuthenticated || onboarding.isOnboardingComplete) {
        await ref.read(onboardingProvider.notifier).clearStaleSessionFlags();
      }
    }

    // A token without the sign-in flag (an interrupted login) left orders and
    // checkout asking a signed-in user to sign in.
    if (AppConfig.useApi && hasSession && !onboarding.isAuthenticated) {
      await ref.read(onboardingProvider.notifier).markAuthenticated();
    }

    if (!mounted) return;
    final destination = resolvePostSplashLocation(
      onboarding: ref.read(onboardingProvider),
      accessToken: accessToken,
    );
    // Checked behind the first screen so a slow network never holds up launch.
    // An expired token is refreshed by the API client on the way.
    if (AppConfig.useApi && hasSession) {
      unawaited(
        _leaveIfDisabled(
          ref.read(apiClientProvider),
          ref.read(tokenStorageProvider),
          GoRouter.of(context),
        ),
      );
    }
    context.go(destination);
  }

  static Future<void> _leaveIfDisabled(
    ApiClient api,
    TokenStorage tokens,
    GoRouter router,
  ) async {
    try {
      await api.getJson('/v1/me');
    } on ApiException catch (error) {
      if (!error.isAccountDisabled) return;
      await tokens.clear();
      router.go(AppRoutes.accountDisabled, extra: error.message);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    // Mark matches the native launch image (96pt, centred) so the hand-off is
    // seamless; it then lifts while the wordmark and tagline fade in.
    const markSize = 96.0;
    final lift = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    final reveal = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.35, 0.85, curve: Curves.easeOut),
    );
    final tagline = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.55, 1.0, curve: Curves.easeOut),
    );

    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _intro,
            builder: (context, _) {
              return Align(
                alignment: Alignment.center,
                child: Transform.translate(
                  offset: Offset(0, -r.rh(70) * lift.value),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 1 + 0.06 * (1 - (2 * lift.value - 1).abs()),
                        child: Image.asset(
                          'assets/branding/gloxal_mark.png',
                          width: markSize,
                          height: markSize,
                        ),
                      ),
                      SizedBox(height: r.rh(20)),
                      Opacity(
                        opacity: reveal.value,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - reveal.value)),
                          child: Image.asset(
                            'assets/branding/gloxal_wordmark_text.png',
                            height: r.rw(34),
                          ),
                        ),
                      ),
                      SizedBox(height: r.rh(12)),
                      Opacity(
                        opacity: tagline.value,
                        child: Text(
                          AppConstants.tagline,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.figtree(
                            color: AppColors.textSecondary,
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: MediaQuery.paddingOf(context).bottom + r.rh(40),
            child: Center(
              child: FadeTransition(
                opacity: tagline,
                child: SizedBox(
                  width: r.rw(120),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      minHeight: 4,
                      color: AppColors.welcomeButton,
                      backgroundColor: Color(0xFFE9EAF2),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
