import 'package:flutter/material.dart';

enum JobApplyAction { applyNow, whatsApp }

class JobListing {
  const JobListing({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.salaryLabel,
    required this.distance,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.applyAction,
    this.whatsappNumber,
    this.isSponsored = false,
    this.adId,
    this.jobType = '',
    this.salaryMinor = 0,
    this.distanceKm,
    this.vendorId = '',
    this.vendorName = '',
    this.vendorLocality,
    this.vendorImageUrl,
    this.vendorVerified = false,
    this.vendorRating = 0,
    this.postedAt,
  });

  /// "Full-time", "Part-time", as the employer wrote it.
  final String jobType;

  /// Highest monthly pay, for sorting.
  final int salaryMinor;
  final double? distanceKm;

  /// The shop that posted it.
  final String vendorId;
  final String vendorName;
  final String? vendorLocality;
  final String? vendorImageUrl;
  final bool vendorVerified;
  final double vendorRating;
  final DateTime? postedAt;

  final String id;
  final String title;
  final String subtitle;
  final String salaryLabel;
  final String distance;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final JobApplyAction applyAction;
  final String? whatsappNumber;
  final bool isSponsored;
  final String? adId;
}

/// A job opened on its own page: the listing, the full description and the
/// signed-in user's application, if any.
class JobDetail {
  const JobDetail({
    required this.listing,
    required this.description,
    this.vendorPhone,
    this.applicationStatus,
    this.appliedAt,
  });

  final JobListing listing;
  final String description;
  final String? vendorPhone;

  /// SUBMITTED, VIEWED, ACCEPTED or REJECTED; null when not applied.
  final String? applicationStatus;
  final DateTime? appliedAt;

  bool get hasApplied => applicationStatus != null;
}
