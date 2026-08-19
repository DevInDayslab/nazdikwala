import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import '../domain/onboarding_state.dart';

const onboardingStateStorageKey = 'onboarding_state';

class OnboardingLocalStore {
  OnboardingLocalStore(this._prefs);

  final SharedPreferences _prefs;

  OnboardingState load() {
    final raw = _prefs.getString(onboardingStateStorageKey);
    if (raw == null || raw.isEmpty) {
      return const OnboardingState();
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return const OnboardingState();
      }
      return OnboardingState.fromJson(Map<String, dynamic>.from(decoded));
    } on FormatException {
      return const OnboardingState();
    }
  }

  Future<void> save(OnboardingState state) {
    return _prefs.setString(
      onboardingStateStorageKey,
      jsonEncode(state.toJson()),
    );
  }
}

final onboardingLocalStoreProvider = Provider<OnboardingLocalStore>((ref) {
  return OnboardingLocalStore(ref.watch(sharedPreferencesProvider));
});
