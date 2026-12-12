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
  });

  /// "Full-time", "Part-time", as the employer wrote it.
  final String jobType;

  /// Highest monthly pay, for sorting.
  final int salaryMinor;
  final double? distanceKm;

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
