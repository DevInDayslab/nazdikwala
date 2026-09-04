import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> prefsWith({
    Map<String, Object> values = const {},
  }) async {
    SharedPreferences.setMockInitialValues(values);
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    for (final entry in values.entries) {
      final value = entry.value;
      if (value is String) {
        await prefs.setString(entry.key, value);
      }
    }
    return prefs;
  }

  ProviderContainer containerWith(SharedPreferences prefs) {
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('new session without completion is not onboarded', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);

    expect(container.read(onboardingProvider).isOnboardingComplete, isFalse);
    expect(container.read(onboardingProvider).isAuthenticated, isFalse);
    expect(container.read(onboardingProvider).city, isEmpty);
    expect(container.read(onboardingProvider).street, isEmpty);
    expect(container.read(onboardingProvider).hasUserChosenLocation, isFalse);
  });

  test('completed onboarding is restored in a later session', () async {
    final prefs = await prefsWith();
    final firstSession = containerWith(prefs);

    firstSession.read(onboardingProvider.notifier).setPhoneNumber('9876543210');
    firstSession.read(onboardingProvider.notifier).setFullName('Rahul Sharma');
    firstSession.read(onboardingProvider.notifier).setAddress(
          houseNumber: '24B',
          city: 'Bhopal',
          latitude: 23.25,
          longitude: 77.41,
        );
    await firstSession.read(onboardingProvider.notifier).markAuthenticated();
    await firstSession.read(onboardingProvider.notifier).completeOnboarding();

    final secondSession = containerWith(prefs);
    final restored = secondSession.read(onboardingProvider);

    expect(restored.isOnboardingComplete, isTrue);
    expect(restored.isAuthenticated, isTrue);
    expect(restored.phoneNumber, '9876543210');
    expect(restored.fullName, 'Rahul Sharma');
    expect(restored.houseNumber, '24B');
    expect(restored.city, 'Bhopal');
    expect(restored.latitude, 23.25);
    expect(restored.longitude, 77.41);
  });

  test('clearStaleSessionFlags resets auth completion markers', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);

    await container.read(onboardingProvider.notifier).markAuthenticated();
    await container.read(onboardingProvider.notifier).completeOnboarding();
    await container.read(onboardingProvider.notifier).clearStaleSessionFlags();

    final cleared = container.read(onboardingProvider);
    expect(cleared.isAuthenticated, isFalse);
    expect(cleared.isOnboardingComplete, isFalse);
  });

  test('markAuthenticated stores the session name when provided', () async {
    final prefs = await prefsWith();
    final container = containerWith(prefs);

    await container.read(onboardingProvider.notifier).markAuthenticated(
          fullName: 'Asha',
        );

    expect(container.read(onboardingProvider).isAuthenticated, isTrue);
    expect(container.read(onboardingProvider).fullName, 'Asha');
  });
}
