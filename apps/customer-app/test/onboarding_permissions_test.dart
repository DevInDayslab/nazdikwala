import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/application/onboarding_permissions.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/repository/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

void main() {
  test('prompts for location only when it is not already allowed', () {
    expect(
      nextOnboardingAdvance(
        hasChosenLocation: false,
        locationAllowed: false,
        notificationsAllowed: false,
      ),
      OnboardingAdvanceAction.promptLocation,
    );
  });

  test('captures silently when location is already allowed', () {
    expect(
      nextOnboardingAdvance(
        hasChosenLocation: false,
        locationAllowed: true,
        notificationsAllowed: false,
      ),
      OnboardingAdvanceAction.captureLocation,
    );
  });

  test('prompts for notifications only when they are not already allowed', () {
    expect(
      nextOnboardingAdvance(
        hasChosenLocation: true,
        locationAllowed: true,
        notificationsAllowed: false,
      ),
      OnboardingAdvanceAction.promptNotifications,
    );
  });

  test(
    'skips remaining onboarding when both permissions are already allowed',
    () {
      expect(
        nextOnboardingAdvance(
          hasChosenLocation: true,
          locationAllowed: true,
          notificationsAllowed: true,
        ),
        OnboardingAdvanceAction.finish,
      );
      expect(
        nextOnboardingAdvance(
          hasChosenLocation: false,
          locationAllowed: true,
          notificationsAllowed: true,
        ),
        OnboardingAdvanceAction.captureLocation,
      );
    },
  );

  testWidgets(
    'completeOnboardingSession finishes without waiting on prefs API',
    (tester) async {
      AppConfig.useApiOverride = true;
      addTearDown(() => AppConfig.useApiOverride = null);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final slow = _SlowNotificationRepo();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            profileRepositoryProvider.overrideWithValue(slow),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                return TextButton(
                  onPressed: () {
                    completeOnboardingSession(ref, notificationsEnabled: true);
                  },
                  child: const Text('finish'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('finish'));
      await tester.pump();
      await tester.pump();

      final container = ProviderScope.containerOf(
        tester.element(find.text('finish')),
      );
      expect(container.read(onboardingProvider).isOnboardingComplete, isTrue);
      expect(slow.updateStarted, isTrue);
      expect(slow.updateFinished, isFalse);
    },
  );
}

class _SlowNotificationRepo extends FakeProfileRepository {
  var updateStarted = false;
  var updateFinished = false;
  final _gate = Completer<void>();

  void complete() => _gate.complete();

  @override
  Future<UserProfile> updateProfile({
    String? name,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? profileImageUrl,
    bool? orderUpdatesEnabled,
    bool? offersEnabled,
    bool? smsAlertsEnabled,
  }) async {
    updateStarted = true;
    await _gate.future;
    updateFinished = true;
    return super.updateProfile(
      name: name,
      email: email,
      gender: gender,
      dateOfBirth: dateOfBirth,
      profileImageUrl: profileImageUrl,
      orderUpdatesEnabled: orderUpdatesEnabled,
      offersEnabled: offersEnabled,
      smsAlertsEnabled: smsAlertsEnabled,
    );
  }
}
