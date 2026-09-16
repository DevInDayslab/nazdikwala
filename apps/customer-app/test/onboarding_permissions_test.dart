import 'package:customer_app/features/onboarding/application/onboarding_permissions.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('skips remaining onboarding when both permissions are already allowed',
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
  });
}
