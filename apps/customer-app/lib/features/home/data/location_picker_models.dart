class PopularLocality {
  const PopularLocality({
    required this.id,
    required this.name,
    required this.city,
    required this.pincode,
    required this.distanceLabel,
  });

  final String id;
  final String name;
  final String city;
  final String pincode;
  final String distanceLabel;

  String get title => '$name, $city';
}

class DetectedLocation {
  const DetectedLocation({
    required this.label,
    required this.street,
    required this.city,
    required this.pincode,
  });

  final String label;
  final String street;
  final String city;
  final String pincode;
}
