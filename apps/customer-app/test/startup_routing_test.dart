import 'dart:convert';

import 'package:customer_app/core/routing/app_router.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/onboarding/application/startup_routing.dart';
import 'package:customer_app/features/onboarding/data/onboarding_local_store.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

    test(
      'goes home when session, onboarding, and coordinates are complete',
      () {
        expect(
          resolvePostSplashLocation(
            onboarding: const OnboardingState(
              isAuthenticated: true,
              isOnboardingComplete: true,
              fullName: 'Rahul',
              latitude: 28.61,
              longitude: 77.21,
            ),
            accessToken: 'token',
            useApi: true,
          ),
          AppRoutes.home,
        );
      },
    );

    test('sends complete sessions without coordinates to location', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
            fullName: 'Rahul',
          ),
          accessToken: 'token',
          useApi: true,
        ),
        AppRoutes.location,
      );
    });

    test('uses local auth flag when API mode is off', () {
      expect(
        resolvePostSplashLocation(
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
            fullName: 'Rahul',
            latitude: 28.61,
            longitude: 77.21,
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

    test('leaves the login screens alone until the sign-in is recorded', () {
      for (final path in [AppRoutes.welcome, AppRoutes.otp]) {
        expect(
          redirectForAuthGuard(
            path: path,
            onboarding: const OnboardingState(),
            accessToken: 'token',
            useApi: true,
          ),
          isNull,
        );
      }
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

    test('blocks home until the user has chosen coordinates', () {
      expect(
        redirectForAuthGuard(
          path: AppRoutes.home,
          onboarding: const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
            fullName: 'Rahul',
          ),
          accessToken: 'token',
          useApi: true,
        ),
        AppRoutes.location,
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

  test(
    'redirect sees tokens saved to secure storage on the shared instance',
    () async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        onboardingStateStorageKey,
        jsonEncode(
          const OnboardingState(
            isAuthenticated: true,
            isOnboardingComplete: true,
            fullName: 'Rahul',
            latitude: 28.61,
            longitude: 77.21,
          ).toJson(),
        ),
      );

      final tokens = TokenStorage(
        prefs,
        secureStorage: const FlutterSecureStorage(),
      );
      await tokens.saveTokens(
        accessToken: 'access-after-otp',
        refreshToken: 'refresh-after-otp',
      );

      expect(
        redirectAppNavigation(
          path: AppRoutes.home,
          prefs: prefs,
          tokens: tokens,
        ),
        isNull,
      );
      expect(
        redirectAppNavigation(
          path: AppRoutes.otp,
          prefs: prefs,
          tokens: tokens,
        ),
        AppRoutes.home,
      );
      expect(
        redirectAppNavigation(path: AppRoutes.home, prefs: prefs),
        AppRoutes.welcome,
      );
    },
  );
}
