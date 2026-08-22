import 'dart:convert';

import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/features/onboarding/application/startup_routing.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('resolvePostSplashLocation', () {
    test('sends unauthenticated users to welcome/login', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(isOnboardingComplete: true),
          accessToken: null,
          useApi: true,
        ),
        AppRoutes.welcome,
      );
    });

    test('ignores stale onboarding-complete without token in API mode', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
          ),
          accessToken: '',
          useApi: true,
        ),
        AppRoutes.welcome,
      );
    });

    test('resumes onboarding when authenticated but incomplete', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(isAuthenticated: true),
          accessToken: 'token',
          useApi: true,
        ),
        AppRoutes.name,
      );
    });

    test('goes home when session and onboarding are complete', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
          ),
          accessToken: 'token',
          useApi: true,
        ),
        AppRoutes.home,
      );
    });

    test('uses local auth flag when API mode is off', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
          ),
          accessToken: null,
          useApi: false,
        ),
        AppRoutes.home,
      );
    });
  });

  group('redirectForAuthGuard', () {
    test('blocks home without a session', () {
      expect(
        redirectForAuthGuard(
          path: AppRoutes.home,
          onboarding: const OnboardingState(isOnboardingComplete: true),
          accessToken: null,
          useApi: true,
        ),
        AppRoutes.welcome,
      );
    });

    test('allows welcome and otp without a session', () {
      expect(
        redirectForAuthGuard(
          path: AppRoutes.welcome,
          onboarding: const OnboardingState(),
          accessToken: null,
          useApi: true,
        ),
        isNull,
      );
      expect(
        redirectForAuthGuard(
          path: AppRoutes.otp,
          onboarding: const OnboardingState(),
          accessToken: null,
          useApi: true,
        ),
        isNull,
      );
    });

    test('keeps splash unredirected', () {
      expect(
        redirectForAuthGuard(
          path: AppRoutes.splash,
          onboarding: const OnboardingState(),
          accessToken: null,
          useApi: true,
        ),
        isNull,
      );
    });
  });

  test('onboarding state round-trips through json for redirect loader', () {
    const state = OnboardingState(
      phoneNumber: '9876543210',
      isAuthenticated: true,
      isOnboardingComplete: true,
    );
    final encoded = jsonEncode(state.toJson());
    final restored = OnboardingState.fromJson(
      Map<String, dynamic>.from(jsonDecode(encoded) as Map),
    );
    expect(restored.isOnboardingComplete, isTrue);
    expect(restored.isAuthenticated, isTrue);
  });
}
