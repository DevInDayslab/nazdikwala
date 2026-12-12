import '../../onboarding/domain/onboarding_state.dart';

/// First line of the home header: the saved label, else the city.
String homeLocationName(OnboardingState location) {
  final label = location.addressLabel.trim();
  if (label.isNotEmpty) return label;
  final city = location.city.trim();
  return city.isNotEmpty ? city : 'Choose location';
}

/// Second line: the full address with empty and repeated parts left out.
String homeAddressLine(OnboardingState location) => {
  location.houseNumber.trim(),
  location.street.trim(),
  location.city.trim(),
  location.pincode.trim(),
}.where((part) => part.isNotEmpty).join(', ');
