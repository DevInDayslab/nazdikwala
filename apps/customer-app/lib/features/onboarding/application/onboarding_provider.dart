import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/onboarding_local_store.dart';
import '../domain/onboarding_state.dart';

export '../domain/onboarding_state.dart';

class OnboardingNotifier extends Notifier<OnboardingState> {
  OnboardingLocalStore get _store => ref.read(onboardingLocalStoreProvider);

  @override
  OnboardingState build() {
    return _store.load();
  }

  void setPhoneNumber(String phone) {
    state = state.copyWith(phoneNumber: phone);
    _persist();
  }

  void setFullName(String name) {
    state = state.copyWith(fullName: name);
    _persist();
  }

  void setOtpRequestId(String otpRequestId) {
    state = state.copyWith(otpRequestId: otpRequestId);
    _persist();
  }

  void setAddress({
    String? houseNumber,
    String? street,
    String? city,
    String? pincode,
    String? addressLabel,
    double? latitude,
    double? longitude,
  }) {
    state = state.copyWith(
      houseNumber: houseNumber,
      street: street,
      city: city,
      pincode: pincode,
      addressLabel: addressLabel,
      latitude: latitude,
      longitude: longitude,
    );
    _persist();
  }

  Future<void> markAuthenticated({String? fullName}) {
    final trimmedName = fullName?.trim();
    state = state.copyWith(
      isAuthenticated: true,
      fullName: (trimmedName != null && trimmedName.isNotEmpty)
          ? trimmedName
          : null,
    );
    return _persist();
  }

  Future<void> completeOnboarding() {
    state = state.copyWith(isOnboardingComplete: true);
    return _persist();
  }

  /// Clears local auth/onboarding completion when there is no usable session.
  Future<void> clearStaleSessionFlags() {
    state = state.copyWith(
      isAuthenticated: false,
      isOnboardingComplete: false,
      otpRequestId: '',
    );
    return _persist();
  }

  Future<void> _persist() {
    return _store.save(state);
  }

  void reset() {
    state = const OnboardingState();
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
      OnboardingNotifier.new,
    );
