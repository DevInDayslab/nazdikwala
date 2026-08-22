import 'dart:convert';

import 'package:customer_app/features/onboarding/data/onboarding_local_store.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Seeds prefs so router auth guards allow protected app routes in widget tests.
Future<SharedPreferences> prefsWithCompletedSession() async {
  SharedPreferences.setMockInitialValues({
    'auth_access_token': 'test-access-token',
    'auth_refresh_token': 'test-refresh-token',
    onboardingStateStorageKey: jsonEncode(
      const OnboardingState(
        phoneNumber: '9876543210',
        fullName: 'Test User',
        houseNumber: '1',
        isAuthenticated: true,
        isOnboardingComplete: true,
      ).toJson(),
    ),
  });
  return SharedPreferences.getInstance();
}
