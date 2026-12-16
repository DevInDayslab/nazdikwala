import '../../../core/network/api_url_resolver.dart';
import '../../store/domain/operating_hours.dart';

class VendorOperatingHourEntry {
  const VendorOperatingHourEntry({
    required this.dayOfWeek,
    required this.opensAt,
    required this.closesAt,
    this.isClosed = false,
  });

  final int dayOfWeek;
  final String opensAt;
  final String closesAt;
  final bool isClosed;

  factory VendorOperatingHourEntry.fromJson(Map<String, dynamic> json) {
    return VendorOperatingHourEntry(
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 0,
      opensAt: json['opensAt'] as String? ?? '09:00',
      closesAt: json['closesAt'] as String? ?? '22:30',
      isClosed: json['isClosed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'dayOfWeek': dayOfWeek,
      'opensAt': opensAt,
      'closesAt': closesAt,
      'isClosed': isClosed,
    };
  }
}

class VendorPaymentProfile {
  const VendorPaymentProfile({this.paymentFlow, this.upiId, this.upiQrUrl});

  final String? paymentFlow;
  final String? upiId;
  final String? upiQrUrl;

  factory VendorPaymentProfile.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const VendorPaymentProfile();
    return VendorPaymentProfile(
      paymentFlow: json['paymentFlow'] as String?,
      upiId: json['upiId'] as String?,
      upiQrUrl: json['upiQrUrl'] as String?,
    );
  }
}

class VendorProfile {
  const VendorProfile({
    required this.id,
    required this.name,
    this.nazdikwalaId,
    this.category,
    this.categorySlug,
    this.description,
    this.address,
    this.locality,
    this.phone,
    this.coverImageUrl,
    this.coverMedia = const [],
    this.imageUrl,
    this.isVerified = false,
    this.verificationStatus,
    this.operationalStatus,
    this.isOpen = false,
    this.isLateNight = false,
    this.supportsDelivery = true,
    this.supportsBooking = false,
    this.deliveryFeeMinor = 0,
    this.operatingHours = const [],
    this.paymentProfile,
  });

  final String id;
  final String name;
  final String? nazdikwalaId;
  final String? category;
  final String? categorySlug;
  final String? description;
  final String? address;
  final String? locality;
  final String? phone;
  final String? coverImageUrl;

  /// Shop background gallery: photos and short videos, in order.
  final List<CoverMediaItem> coverMedia;
  final String? imageUrl;
  final bool isVerified;
  final String? verificationStatus;
  final String? operationalStatus;
  final bool isOpen;
  final bool isLateNight;
  final bool supportsDelivery;
  final bool supportsBooking;
  final int deliveryFeeMinor;
  final List<VendorOperatingHourEntry> operatingHours;
  final VendorPaymentProfile? paymentProfile;

  factory VendorProfile.fromJson(Map<String, dynamic> json) {
    final rawHours = json['operatingHours'];
    final hours = <VendorOperatingHourEntry>[];
    if (rawHours is List) {
      for (final entry in rawHours) {
        if (entry is Map<String, dynamic>) {
          hours.add(VendorOperatingHourEntry.fromJson(entry));
        } else if (entry is Map) {
          hours.add(
            VendorOperatingHourEntry.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final payment = json['paymentProfile'];
    final verificationStatus = json['verificationStatus'] as String?;
    return VendorProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? 'Your shop',
      nazdikwalaId: json['nazdikwalaId'] as String?,
      category: json['category'] as String?,
      categorySlug: json['categorySlug'] as String?,
      description: json['description'] as String?,
      address: json['address'] as String?,
      locality: json['locality'] as String?,
      phone: json['phone'] as String?,
      coverImageUrl: ApiUrlResolver.resolve(json['coverImageUrl'] as String?),
      coverMedia: [
        for (final item in json['coverMedia'] as List<dynamic>? ?? const [])
          if (item is Map<String, dynamic> && item['url'] is String)
            CoverMediaItem(
              url: ApiUrlResolver.resolve(item['url'] as String) ?? '',
              isVideo: item['type'] == 'VIDEO',
            ),
      ],
      imageUrl: ApiUrlResolver.resolve(json['imageUrl'] as String?),
      isVerified:
          json['isVerified'] as bool? ?? verificationStatus == 'VERIFIED',
      verificationStatus: verificationStatus,
      operationalStatus: json['operationalStatus'] as String?,
      isOpen: json['isOpen'] as bool? ?? false,
      isLateNight: json['isLateNight'] as bool? ?? false,
      supportsDelivery: json['supportsDelivery'] as bool? ?? true,
      supportsBooking: json['supportsBooking'] as bool? ?? false,
      deliveryFeeMinor: (json['deliveryFeeMinor'] as num?)?.toInt() ?? 0,
      operatingHours: hours,
      paymentProfile: payment is Map<String, dynamic>
          ? VendorPaymentProfile.fromJson(payment)
          : payment is Map
          ? VendorPaymentProfile.fromJson(Map<String, dynamic>.from(payment))
          : null,
    );
  }

  VendorProfile copyWith({
    String? operationalStatus,
    bool? isOpen,
    bool? isLateNight,
  }) {
    return VendorProfile(
      id: id,
      name: name,
      nazdikwalaId: nazdikwalaId,
      category: category,
      categorySlug: categorySlug,
      description: description,
      address: address,
      locality: locality,
      phone: phone,
      coverImageUrl: coverImageUrl,
      coverMedia: coverMedia,
      imageUrl: imageUrl,
      isVerified: isVerified,
      verificationStatus: verificationStatus,
      operationalStatus: operationalStatus ?? this.operationalStatus,
      isOpen: isOpen ?? this.isOpen,
      isLateNight: isLateNight ?? this.isLateNight,
      supportsDelivery: supportsDelivery,
      supportsBooking: supportsBooking,
      deliveryFeeMinor: deliveryFeeMinor,
      operatingHours: operatingHours,
      paymentProfile: paymentProfile,
    );
  }

  static VendorProfile preview({
    String id = 'preview-vendor',
    String name = 'Sharma General Store',
    String nazdikwalaId = 'NZK-48213',
    bool isVerified = true,
    String? verificationStatus,
  }) {
    return VendorProfile(
      id: id,
      name: name,
      nazdikwalaId: nazdikwalaId,
      isVerified: isVerified,
      verificationStatus:
          verificationStatus ?? (isVerified ? 'VERIFIED' : 'PENDING'),
      isOpen: true,
      operationalStatus: 'OPEN',
    );
  }

  OperatingHoursConfig toOperatingHoursConfig() {
    if (operatingHours.isEmpty) {
      return OperatingHoursConfig.defaults();
    }

    final byDay = <Weekday, DaySchedule>{};
    for (final entry in operatingHours) {
      final weekday = _weekdayFromApiDay(entry.dayOfWeek);
      byDay[weekday] = DaySchedule(
        day: weekday,
        isClosed: entry.isClosed,
        openMinutes: _parseApiTime(entry.opensAt),
        closeMinutes: _parseApiTime(entry.closesAt),
      );
    }

    final defaults = OperatingHoursConfig.defaults();
    return OperatingHoursConfig(
      autoAvailabilityEnabled: true,
      manualOnline: isOpen,
      days: [
        for (final day in Weekday.values)
          byDay[day] ?? defaults.scheduleFor(day),
      ],
    );
  }

  static List<VendorOperatingHourEntry> fromOperatingHoursConfig(
    OperatingHoursConfig config,
  ) {
    return [
      for (final day in config.days)
        VendorOperatingHourEntry(
          dayOfWeek: _apiDayFromWeekday(day.day),
          opensAt: _apiTimeFromMinutes(day.openMinutes),
          closesAt: _apiTimeFromMinutes(day.closeMinutes),
          isClosed: day.isClosed,
        ),
    ];
  }
}

int _parseApiTime(String value) {
  final trimmed = value.trim();
  final match24 = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(trimmed);
  if (match24 != null) {
    return int.parse(match24.group(1)!) * 60 + int.parse(match24.group(2)!);
  }
  final match12 = RegExp(
    r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
    caseSensitive: false,
  ).firstMatch(trimmed);
  if (match12 != null) {
    var hours = int.parse(match12.group(1)!) % 12;
    final minutes = int.parse(match12.group(2)!);
    if (match12.group(3)!.toUpperCase() == 'PM') {
      hours += 12;
    }
    return hours * 60 + minutes;
  }
  return 9 * 60;
}

String _apiTimeFromMinutes(int minutes) {
  final clamped = minutes.clamp(0, 24 * 60 - 1);
  final hours = clamped ~/ 60;
  final mins = clamped % 60;
  return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
}

Weekday _weekdayFromApiDay(int dayOfWeek) {
  return Weekday.values[(dayOfWeek + 6) % 7];
}

int _apiDayFromWeekday(Weekday day) => (day.index + 1) % 7;

/// One photo or video in the shop background.
class CoverMediaItem {
  const CoverMediaItem({required this.url, this.isVideo = false});

  final String url;
  final bool isVideo;
}
