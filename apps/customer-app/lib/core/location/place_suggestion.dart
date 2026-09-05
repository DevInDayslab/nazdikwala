class PlaceSuggestion {
  const PlaceSuggestion({
    required this.name,
    required this.city,
    required this.pincode,
    required this.latitude,
    required this.longitude,
    this.subtitle,
  });

  final String name;
  final String city;
  final String pincode;
  final double latitude;
  final double longitude;
  final String? subtitle;

  String get title => city.isEmpty ? name : '$name, $city';
}
