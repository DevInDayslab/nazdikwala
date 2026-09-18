import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/data/profile_models.dart';

SavedAddress? selectedCheckoutAddress(List<SavedAddress> addresses) {
  for (final address in addresses) {
    if (address.isDefault) {
      return address;
    }
  }
  return addresses.isNotEmpty ? addresses.first : null;
}

String checkoutDeliveryAddressLine({
  required List<SavedAddress> addresses,
  required OnboardingState onboarding,
}) {
  final selected = selectedCheckoutAddress(addresses);
  if (selected == null) {
    return '';
  }

  final name = onboarding.fullName.trim();
  if (name.isEmpty) {
    return selected.fullLine;
  }
  return '$name, ${selected.fullLine}';
}
