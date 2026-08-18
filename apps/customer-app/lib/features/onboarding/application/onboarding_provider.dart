import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnboardingState {
  const OnboardingState({
    this.phoneNumber = '',
    this.fullName = '',
    this.houseNumber = '',
    this.street = 'MP Nagar Zone 2',
    this.city = 'Bhopal',
    this.pincode = '462011',
    this.addressLabel = 'Home',
    this.isAuthenticated = false,
    this.isOnboardingComplete = false,
  });

  final String phoneNumber;
  final String fullName;
  final String houseNumber;
  final String street;
  final String city;
  final String pincode;
  final String addressLabel;
  final bool isAuthenticated;
  final bool isOnboardingComplete;

  OnboardingState copyWith({
    String? phoneNumber,
    String? fullName,
    String? houseNumber,
    String? street,
    String? city,
    String? pincode,
    String? addressLabel,
    bool? isAuthenticated,
    bool? isOnboardingComplete,
  }) {
    return OnboardingState(
      phoneNumber: phoneNumber ?? this.phoneNumber,
      fullName: fullName ?? this.fullName,
      houseNumber: houseNumber ?? this.houseNumber,
      street: street ?? this.street,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      addressLabel: addressLabel ?? this.addressLabel,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isOnboardingComplete: isOnboardingComplete ?? this.isOnboardingComplete,
    );
  }
}

class OnboardingNotifier extends Notifier<OnboardingState> {
  @override
  OnboardingState build() => const OnboardingState();

  void setPhoneNumber(String phone) {
    state = state.copyWith(phoneNumber: phone);
  }

  void setFullName(String name) {
    state = state.copyWith(fullName: name);
  }

  void setAddress({
    String? houseNumber,
    String? street,
    String? city,
    String? pincode,
    String? addressLabel,
  }) {
    state = state.copyWith(
      houseNumber: houseNumber,
      street: street,
      city: city,
      pincode: pincode,
      addressLabel: addressLabel,
    );
  }

  void markAuthenticated() {
    state = state.copyWith(isAuthenticated: true);
  }

  void completeOnboarding() {
    state = state.copyWith(isOnboardingComplete: true);
  }

  void reset() {
    state = const OnboardingState();
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, OnboardingState>(
  OnboardingNotifier.new,
);
