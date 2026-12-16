import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/geo_distance.dart';
import '../../../core/location/location_models.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../../core/theme/app_colors.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/jobs_mock_data.dart';
import '../data/jobs_models.dart';

final jobsListProvider = FutureProvider<List<JobListing>>((ref) async {
  if (!AppConfig.useApi) {
    return JobsMockData.listings;
  }

  await awaitResolvedCoordinates(ref);
  final coords = ref.watch(currentCoordinatesProvider);

  try {
    final body = await ref
        .watch(apiClientProvider)
        .getJson(
          '/v1/jobs',
          queryParameters: {
            'lat': coords.latitude,
            'lng': coords.longitude,
            'radiusMeters': 50000,
          },
        );
    final data = body['data'] as List<dynamic>? ?? [];
    if (data.isEmpty) {
      return const <JobListing>[];
    }

    return data
        .map((item) => _jobFromJson(item as Map<String, dynamic>, coords))
        .toList();
  } on Object {
    rethrow;
  }
});

/// One job for its page. Refetched after applying.
final jobDetailProvider = FutureProvider.autoDispose.family<JobDetail, String>((
  ref,
  jobId,
) async {
  final coords = ref.watch(currentCoordinatesProvider);
  final json = await ref.watch(apiClientProvider).getJson('/v1/jobs/$jobId');
  final application = json['application'] as Map<String, dynamic>?;
  final vendor = json['vendor'] as Map<String, dynamic>?;
  return JobDetail(
    listing: _jobFromJson(json, coords),
    description: (json['description'] as String?)?.trim() ?? '',
    vendorPhone: vendor?['phone'] as String?,
    applicationStatus: application?['status'] as String?,
    appliedAt: DateTime.tryParse(application?['appliedAt'] as String? ?? ''),
  );
});

JobListing _jobFromJson(Map<String, dynamic> json, GeoCoordinates coords) {
  final vendor = json['vendor'] as Map<String, dynamic>?;
  final salaryMin = json['salaryMinMinor'] as int?;
  final salaryMax = json['salaryMaxMinor'] as int?;
  final salaryLabel = _formatSalary(salaryMin, salaryMax);
  final employmentType = json['employmentType'] as String? ?? 'Opening';
  final location = json['location'] as String? ?? 'Near you';
  final vendorWhatsapp = json['vendorWhatsapp'] as String?;
  final hasWhatsapp =
      vendorWhatsapp != null && vendorWhatsapp.trim().isNotEmpty;
  final jobLat = (json['latitude'] as num?)?.toDouble();
  final jobLng = (json['longitude'] as num?)?.toDouble();
  final distance = distanceLabelBetween(
    originLatitude: coords.latitude,
    originLongitude: coords.longitude,
    destinationLatitude: jobLat,
    destinationLongitude: jobLng,
  );

  return JobListing(
    id: json['id'] as String,
    title: json['title'] as String? ?? 'Job opening',
    subtitle: '$employmentType · $location',
    salaryLabel: salaryLabel,
    distance: distance.isEmpty ? 'Near you' : distance,
    icon: LucideIcons.briefcase,
    iconColor: AppColors.categoryJobs,
    iconBgColor: AppColors.categoryJobsBg,
    applyAction: hasWhatsapp
        ? JobApplyAction.whatsApp
        : JobApplyAction.applyNow,
    whatsappNumber: hasWhatsapp ? vendorWhatsapp.trim() : null,
    vendorId: json['vendorId'] as String? ?? '',
    vendorName: vendor?['name'] as String? ?? '',
    vendorLocality: vendor?['locality'] as String?,
    vendorImageUrl: ApiUrlResolver.resolve(vendor?['imageUrl'] as String?),
    vendorVerified: vendor?['isVerified'] as bool? ?? false,
    vendorRating: (vendor?['ratingAverage'] as num?)?.toDouble() ?? 0,
    postedAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
    isSponsored:
        json['isSponsored'] as bool? ?? json['isBoosted'] as bool? ?? false,
    adId: json['adId'] as String?,
    jobType: _jobType(json['employmentType'] as String?),
    salaryMinor: salaryMax ?? salaryMin ?? 0,
    distanceKm: jobLat == null || jobLng == null
        ? null
        : Geolocator.distanceBetween(
                coords.latitude,
                coords.longitude,
                jobLat,
                jobLng,
              ) /
              1000,
  );
}

/// "FULL_TIME" and "full-time" both read as "Full-time".
String _jobType(String? raw) {
  final text = (raw ?? '').trim().replaceAll(RegExp(r'[_ ]+'), '-');
  if (text.isEmpty) return '';
  return text[0].toUpperCase() + text.substring(1).toLowerCase();
}

String _formatSalary(int? minMinor, int? maxMinor) {
  if (minMinor == null && maxMinor == null) {
    return 'Salary negotiable';
  }
  if (minMinor != null && maxMinor != null && minMinor != maxMinor) {
    return '₹${_formatAmount(minMinor)}–${_formatAmount(maxMinor)}/mo';
  }
  final value = minMinor ?? maxMinor!;
  return '₹${_formatAmount(value)}/mo';
}

String _formatAmount(int minor) {
  final raw = (minor ~/ 100).toString();
  if (raw.length <= 3) {
    return raw;
  }

  final last3 = raw.substring(raw.length - 3);
  var rest = raw.substring(0, raw.length - 3);
  final parts = <String>[];
  while (rest.length > 2) {
    parts.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) {
    parts.insert(0, rest);
  }
  return '${parts.join(',')},$last3';
}
