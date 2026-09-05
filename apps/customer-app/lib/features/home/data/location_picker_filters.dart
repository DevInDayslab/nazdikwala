import '../../profile/data/profile_models.dart';

List<SavedAddress> filterSavedAddresses(
  List<SavedAddress> addresses,
  String query,
) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) {
    return addresses;
  }

  return addresses.where((address) {
    return [
      address.label,
      address.houseNumber,
      address.street,
      address.city,
      address.pincode,
    ].any((field) => field.toLowerCase().contains(q));
  }).toList();
}
