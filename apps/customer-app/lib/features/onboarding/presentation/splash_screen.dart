import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/auth/access_token_lifetime.dart';
import '../../../core/auth/account_disabled.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/onboarding_provider.dart';
import '../application/startup_routing.dart';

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
    _timer = Timer(const Duration(milliseconds: 1300), _navigateNext);
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;

    if (AppConfig.useApi) {
      final storage = ref.read(tokenStorageProvider);
      final accessToken = await storage.getAccessToken();
      final refreshToken = await storage.getRefreshToken();
      if (accessTokenNeedsRefresh(accessToken) &&
          refreshToken != null &&
          refreshToken.isNotEmpty) {
        await ref.read(apiClientProvider).refreshSession();
      }
    }

    if (!mounted) return;

    final accessToken = ref.read(tokenStorageProvider).accessTokenOrNull;
    final onboarding = ref.read(onboardingProvider);
    final hasSession = hasUsableAuthSession(
      onboarding: onboarding,
      accessToken: accessToken,
    );

    if (AppConfig.useApi && hasSession) {
      try {
        await ref.read(apiClientProvider).getJson('/v1/me');
      } on ApiException catch (error) {
        if (error.isAccountDisabled) {
          await ref.read(tokenStorageProvider).clear();
          if (!mounted) return;
          context.go(AppRoutes.accountDisabled, extra: error.message);
          return;
        }
      }
    }

    if (!mounted) return;

    // Previous mock/local runs may have left onboarding marked complete without
    // a real auth token. Always prefer the session when USE_API is enabled.
    if (AppConfig.useApi && !hasSession) {
      if (onboarding.isAuthenticated || onboarding.isOnboardingComplete) {
        await ref.read(onboardingProvider.notifier).clearStaleSessionFlags();
      }
    }

    if (!mounted) return;
    final destination = resolvePostSplashLocation(
      onboarding: ref.read(onboardingProvider),
      accessToken: accessToken,
    );
    context.go(destination);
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
