import 'package:url_launcher/url_launcher.dart';

String? mapsLocationQuery({String? name, String? address, String? locality}) {
  final parts = [name, address, locality]
      .map((value) => value?.trim())
      .whereType<String>()
      .where((value) => value.isNotEmpty);
  if (parts.isEmpty) return null;
  return parts.join(', ');
}

Uri? mapsSearchUri({double? latitude, double? longitude, String? query}) {
  final hasCoords = latitude != null && longitude != null;
  final trimmedQuery = query?.trim();
  if (!hasCoords && (trimmedQuery == null || trimmedQuery.isEmpty)) {
    return null;
  }

  if (hasCoords) {
    return Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$latitude,$longitude',
    );
  }
  return Uri.parse(
    'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(trimmedQuery!)}',
  );
}

Future<bool> launchMapsDirections({
  double? latitude,
  double? longitude,
  String? query,
  void Function(String message)? onError,
}) async {
  final uri = mapsSearchUri(
    latitude: latitude,
    longitude: longitude,
    query: query,
  );
  if (uri == null) {
    onError?.call('Location is not available for this shop');
    return false;
  }

  if (!await canLaunchUrl(uri)) {
    onError?.call('Could not open maps');
    return false;
  }

  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched) {
    onError?.call('Could not open maps');
  }
  return launched;
}
