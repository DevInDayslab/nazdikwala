import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';

import 'place_suggestion.dart';

class PlaceSearchException implements Exception {
  const PlaceSearchException([
    this.message = 'Could not search places. Try again.',
  ]);

  final String message;

  @override
  String toString() => message;
}

abstract class PlaceGeocodingService {
  Future<List<PlaceSuggestion>> search(String query);

  Future<PlaceSuggestion> reverse({
    required double latitude,
    required double longitude,
  });
}

class PlatformPlaceGeocodingService implements PlaceGeocodingService {
  PlatformPlaceGeocodingService({Geocoding? geocoding})
    : _geocoding = geocoding ?? Geocoding();

  static const _maxResults = 8;

  final Geocoding _geocoding;

  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return const [];
    }

    try {
      final locations = await _geocoding.locationFromAddress(
        _indiaBiasedQuery(trimmed),
      );
      final suggestions = <PlaceSuggestion>[];
      final seen = <String>{};

      for (final location in locations.take(_maxResults)) {
        final suggestion = await reverse(
          latitude: location.latitude,
          longitude: location.longitude,
        );
        final key =
            '${suggestion.name.toLowerCase()}|${suggestion.city.toLowerCase()}|'
            '${suggestion.latitude.toStringAsFixed(4)}|'
            '${suggestion.longitude.toStringAsFixed(4)}';
        if (seen.add(key)) {
          suggestions.add(suggestion);
        }
      }

      return suggestions;
    } on PlaceSearchException {
      rethrow;
    } on Exception {
      throw const PlaceSearchException();
    }
  }

  @override
  Future<PlaceSuggestion> reverse({
    required double latitude,
    required double longitude,
  }) async {
    try {
      // The platform geocoder can stay silent on a poor network.
      final places = await _geocoding
          .placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 8));
      if (places.isEmpty) {
        return _coordinateFallback(latitude, longitude);
      }
      return _fromPlacemark(places.first, latitude, longitude);
    } on Exception {
      return _coordinateFallback(latitude, longitude);
    }
  }

  String _indiaBiasedQuery(String query) {
    if (query.contains(',')) {
      return query;
    }
    return '$query, India';
  }

  PlaceSuggestion _fromPlacemark(
    Placemark place,
    double latitude,
    double longitude,
  ) {
    final subLocality = place.subLocality?.trim() ?? '';
    final locality = place.locality?.trim() ?? '';
    final adminArea = place.subAdministrativeArea?.trim() ?? '';
    final street = place.street?.trim() ?? '';
    final name = place.name?.trim() ?? '';

    final areaName = subLocality.isNotEmpty
        ? subLocality
        : (street.isNotEmpty ? street : name);
    final city = locality.isNotEmpty
        ? locality
        : (adminArea.isNotEmpty ? adminArea : '');
    final displayName = areaName.isNotEmpty
        ? areaName
        : (city.isNotEmpty ? city : _coordinateLabel(latitude, longitude));

    final subtitleParts = [
      if (street.isNotEmpty && street != displayName) street,
      if (adminArea.isNotEmpty && adminArea != city) adminArea,
    ];

    return PlaceSuggestion(
      name: displayName,
      city: city,
      pincode: place.postalCode?.trim() ?? '',
      latitude: latitude,
      longitude: longitude,
      subtitle: subtitleParts.isEmpty ? null : subtitleParts.join(', '),
    );
  }

  PlaceSuggestion _coordinateFallback(double latitude, double longitude) {
    return PlaceSuggestion(
      name: _coordinateLabel(latitude, longitude),
      city: '',
      pincode: '',
      latitude: latitude,
      longitude: longitude,
    );
  }

  String _coordinateLabel(double latitude, double longitude) {
    return '${latitude.toStringAsFixed(4)}, ${longitude.toStringAsFixed(4)}';
  }
}

final placeGeocodingServiceProvider = Provider<PlaceGeocodingService>(
  (ref) => PlatformPlaceGeocodingService(),
);
