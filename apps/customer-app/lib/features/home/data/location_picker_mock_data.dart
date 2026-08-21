import '../../profile/data/profile_models.dart';
import 'location_picker_models.dart';

abstract final class LocationPickerMockData {
  static const detectedLocation = DetectedLocation(
    label: 'Current',
    street: 'MP Nagar Zone 2',
    city: 'Bhopal',
    pincode: '462011',
  );

  static const popularLocalities = [
    PopularLocality(
      id: 'mp-nagar',
      name: 'MP Nagar',
      city: 'Bhopal',
      pincode: '462011',
      distanceLabel: '0.3 km',
    ),
    PopularLocality(
      id: 'new-market',
      name: 'New Market',
      city: 'Bhopal',
      pincode: '462003',
      distanceLabel: '1.8 km',
    ),
    PopularLocality(
      id: 'arera-colony',
      name: 'Arera Colony',
      city: 'Bhopal',
      pincode: '462016',
      distanceLabel: '2.4 km',
    ),
    PopularLocality(
      id: 'tt-nagar',
      name: 'TT Nagar',
      city: 'Bhopal',
      pincode: '462003',
      distanceLabel: '3.1 km',
    ),
    PopularLocality(
      id: 'db-mall',
      name: 'DB Mall',
      city: 'Bhopal',
      pincode: '462011',
      distanceLabel: '4.5 km',
    ),
    PopularLocality(
      id: 'govindpura',
      name: 'Govindpura',
      city: 'Bhopal',
      pincode: '462023',
      distanceLabel: '5.2 km',
    ),
  ];

  static String distanceForAddress(String addressId) {
    return switch (addressId) {
      'addr-home' => '0.1 km',
      'addr-work' => '1.4 km',
      _ => '2.0 km',
    };
  }

  static List<SavedAddress> filterAddresses(
    List<SavedAddress> addresses,
    String query,
  ) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return addresses;
    }

    return addresses.where((address) {
      return _matches(q, [
        address.label,
        address.houseNumber,
        address.street,
        address.city,
        address.pincode,
      ]);
    }).toList();
  }

  static List<PopularLocality> filterLocalities(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return popularLocalities;
    }

    return popularLocalities.where((locality) {
      return _matches(q, [locality.name, locality.city, locality.pincode]);
    }).toList();
  }

  static bool _matches(String query, List<String> fields) {
    return fields.any((field) => field.toLowerCase().contains(query));
  }
}
