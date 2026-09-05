import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/data/profile_models.dart';

String checkoutDeliveryAddressLine({
  required List<SavedAddress> addresses,
  required OnboardingState onboarding,
}) {
  SavedAddress? selected;
  for (final address in addresses) {
    if (address.isDefault) {
      selected = address;
      break;
    }
  }
  selected ??= addresses.isNotEmpty ? addresses.first : null;

  if (selected != null) {
    final name = onboarding.fullName.trim();
    if (name.isEmpty) {
      return selected.fullLine;
    }
    return '$name, ${selected.fullLine}';
  }

  final parts = <String>[
    if (onboarding.fullName.trim().isNotEmpty) onboarding.fullName.trim(),
    if (onboarding.street.trim().isNotEmpty) onboarding.street.trim(),
    if (onboarding.city.trim().isNotEmpty) onboarding.city.trim(),
    if (onboarding.pincode.trim().isNotEmpty) onboarding.pincode.trim(),
  ];
  if (parts.isNotEmpty) {
    return parts.join(', ');
  }
  return 'Add delivery address';
}
