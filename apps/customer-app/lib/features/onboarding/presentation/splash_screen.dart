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
import '../../../core/widgets/app_logo.dart';
import '../application/onboarding_provider.dart';
import '../application/startup_routing.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 800), _navigateNext);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.splashBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -r.w(0.28),
            right: -r.w(0.22),
            child: Container(
              width: r.w(0.72),
              height: r.w(0.72),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.splashCircle.withValues(alpha: 0.45),
              ),
            ),
          ),
          Positioned(
            bottom: -r.w(0.32),
            left: -r.w(0.26),
            child: Container(
              width: r.w(0.78),
              height: r.w(0.78),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.splashCircle.withValues(alpha: 0.38),
              ),
            ),
          ),
          Column(
            children: [
              SizedBox(height: r.h(0.28)),
              const _SplashLogo(),
              VGapPx(28),
              const _SplashBrandTitle(),
              VGapPx(14),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: r.w(0.103)),
                child: Text(
                  AppConstants.tagline,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w400,
                    height: 1.45,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
              const Spacer(),
              Padding(
                padding: EdgeInsets.only(bottom: r.h(0.066)),
                child: SizedBox(
                  width: r.sp(32),
                  height: r.sp(32),
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                    backgroundColor: Colors.transparent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplashLogo extends StatelessWidget {
  const _SplashLogo();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final size = r.sq(0.267);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(r.rw(24)),
      ),
      child: Center(
        child: AppLogo(size: size * 0.56),
      ),
    );
  }
}

class _SplashBrandTitle extends StatelessWidget {
  const _SplashBrandTitle();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    final fontSize = r.sp(38);
    final base = GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.8,
      height: 1.0,
      color: Colors.white,
    );
    const xGradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFFFC56E),
        AppColors.brandOrange,
        Color(0xFFE85D04),
      ],
    );

    return Text.rich(
      TextSpan(
        style: base,
        children: [
          const TextSpan(text: 'glo'),
          TextSpan(
            text: 'x',
            style: base.copyWith(
              foreground: Paint()
                ..shader = xGradient.createShader(
                  Rect.fromLTWH(0, 0, fontSize * 0.62, fontSize),
                ),
            ),
          ),
          const TextSpan(text: 'al'),
        ],
      ),
    );
  }
}
