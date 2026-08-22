class GeoCoordinates {
  const GeoCoordinates({
    required this.latitude,
    required this.longitude,
    this.source = GeoLocationSource.fallback,
  });

  final double latitude;
  final double longitude;
  final GeoLocationSource source;

  static const bhopal = GeoCoordinates(
    latitude: 23.2599,
    longitude: 77.4126,
    source: GeoLocationSource.fallback,
  );
}

enum GeoLocationSource {
  device,
  savedAddress,
  fallback,
}

enum GeoLocationStatus {
  loading,
  ready,
  permissionDenied,
  serviceDisabled,
  unavailable,
}

class GeoLocationState {
  const GeoLocationState({
    this.status = GeoLocationStatus.loading,
    this.coordinates = GeoCoordinates.bhopal,
    this.message,
  });

  final GeoLocationStatus status;
  final GeoCoordinates coordinates;
  final String? message;

  bool get isReady => status == GeoLocationStatus.ready;

  GeoLocationState copyWith({
    GeoLocationStatus? status,
    GeoCoordinates? coordinates,
    String? message,
  }) {
    return GeoLocationState(
      status: status ?? this.status,
      coordinates: coordinates ?? this.coordinates,
      message: message,
    );
  }
}
