enum ShopLocationStatus {
  idle,
  requestingPermission,
  detecting,
  ready,
  denied,
  permanentlyDenied,
  serviceDisabled,
  error,
}

class ShopLocation {
  const ShopLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracyMeters,
    required this.areaLabel,
    this.capturedAt,
  });

  final double latitude;
  final double longitude;
  final double accuracyMeters;
  final String areaLabel;
  final DateTime? capturedAt;

  String get accuracyLabel {
    if (accuracyMeters <= 0) return 'Pinned manually';
    final meters = accuracyMeters.round().clamp(1, 9999);
    return 'Accurate to ${meters}m';
  }

  bool get isManual => accuracyMeters <= 0;

  ShopLocation copyWith({
    double? latitude,
    double? longitude,
    double? accuracyMeters,
    String? areaLabel,
    DateTime? capturedAt,
  }) {
    return ShopLocation(
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      areaLabel: areaLabel ?? this.areaLabel,
      capturedAt: capturedAt ?? this.capturedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'accuracyMeters': accuracyMeters,
      'areaLabel': areaLabel,
      'capturedAt': capturedAt?.toIso8601String(),
    };
  }

  factory ShopLocation.fromJson(Map<String, dynamic> json) {
    return ShopLocation(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      accuracyMeters: (json['accuracyMeters'] as num?)?.toDouble() ?? 0,
      areaLabel: json['areaLabel'] as String? ?? 'Current location',
      capturedAt: json['capturedAt'] is String
          ? DateTime.tryParse(json['capturedAt'] as String)
          : null,
    );
  }
}

class ShopLocationState {
  const ShopLocationState({
    this.status = ShopLocationStatus.idle,
    this.location,
    this.errorMessage,
  });

  final ShopLocationStatus status;
  final ShopLocation? location;
  final String? errorMessage;

  bool get hasLocation => location != null;
  bool get isBusy =>
      status == ShopLocationStatus.requestingPermission ||
      status == ShopLocationStatus.detecting;

  /// Permission denied, GPS off, or detection failure — show retry / manual pick.
  bool get needsLocationRecovery =>
      status == ShopLocationStatus.denied ||
      status == ShopLocationStatus.permanentlyDenied ||
      status == ShopLocationStatus.serviceDisabled ||
      status == ShopLocationStatus.error;

  ShopLocationState copyWith({
    ShopLocationStatus? status,
    ShopLocation? location,
    String? errorMessage,
    bool clearError = false,
    bool clearLocation = false,
  }) {
    return ShopLocationState(
      status: status ?? this.status,
      location: clearLocation ? null : (location ?? this.location),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
