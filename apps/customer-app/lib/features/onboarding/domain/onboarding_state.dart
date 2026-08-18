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

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber,
      'fullName': fullName,
      'houseNumber': houseNumber,
      'street': street,
      'city': city,
      'pincode': pincode,
      'addressLabel': addressLabel,
      'isAuthenticated': isAuthenticated,
      'isOnboardingComplete': isOnboardingComplete,
    };
  }

  factory OnboardingState.fromJson(Map<String, dynamic> json) {
    return OnboardingState(
      phoneNumber: json['phoneNumber'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      houseNumber: json['houseNumber'] as String? ?? '',
      street: json['street'] as String? ?? 'MP Nagar Zone 2',
      city: json['city'] as String? ?? 'Bhopal',
      pincode: json['pincode'] as String? ?? '462011',
      addressLabel: json['addressLabel'] as String? ?? 'Home',
      isAuthenticated: json['isAuthenticated'] as bool? ?? false,
      isOnboardingComplete: json['isOnboardingComplete'] as bool? ?? false,
    );
  }
}
