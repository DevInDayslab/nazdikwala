class OnboardingState {
  const OnboardingState({
    this.phoneNumber = '',
    this.fullName = '',
    this.houseNumber = '',
    this.street = '',
    this.city = '',
    this.pincode = '',
    this.addressLabel = '',
    this.latitude,
    this.longitude,
    this.otpRequestId = '',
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
  final double? latitude;
  final double? longitude;
  final String otpRequestId;
  final bool isAuthenticated;
  final bool isOnboardingComplete;

  bool get hasUserChosenLocation => latitude != null && longitude != null;

  OnboardingState copyWith({
    String? phoneNumber,
    String? fullName,
    String? houseNumber,
    String? street,
    String? city,
    String? pincode,
    String? addressLabel,
    double? latitude,
    double? longitude,
    String? otpRequestId,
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
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      otpRequestId: otpRequestId ?? this.otpRequestId,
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
      'latitude': latitude,
      'longitude': longitude,
      'otpRequestId': otpRequestId,
      'isAuthenticated': isAuthenticated,
      'isOnboardingComplete': isOnboardingComplete,
    };
  }

  factory OnboardingState.fromJson(Map<String, dynamic> json) {
    return OnboardingState(
      phoneNumber: json['phoneNumber'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      houseNumber: json['houseNumber'] as String? ?? '',
      street: json['street'] as String? ?? '',
      city: json['city'] as String? ?? '',
      pincode: json['pincode'] as String? ?? '',
      addressLabel: json['addressLabel'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      otpRequestId: json['otpRequestId'] as String? ?? '',
      isAuthenticated: json['isAuthenticated'] as bool? ?? false,
      isOnboardingComplete: json['isOnboardingComplete'] as bool? ?? false,
    );
  }
}
