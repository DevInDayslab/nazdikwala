import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'jobs_models.dart';

abstract final class JobsMockData {
  static const listings = [
    JobListing(
      id: 'sharma-dairy-delivery',
      title: 'Delivery Boy needed at Sharma Dairy',
      subtitle: 'Full-time · Immediate joining',
      salaryLabel: '₹12,000/mo',
      distance: '50 m away',
      jobType: 'Full-time',
      salaryMinor: 1200000,
      distanceKm: 0.05,
      icon: LucideIcons.briefcase,
      iconColor: Color(0xFF3F4195),
      iconBgColor: Color(0xFFEEF2FF),
      applyAction: JobApplyAction.applyNow,
    ),
    JobListing(
      id: 'punjabi-dhaba-kitchen',
      title: 'Kitchen Helper — Punjabi Dhaba',
      subtitle: 'Part-time · Evenings',
      salaryLabel: '₹8,000/mo',
      distance: '300 m away',
      jobType: 'Part-time',
      salaryMinor: 800000,
      distanceKm: 0.3,
      icon: LucideIcons.utensils,
      iconColor: Color(0xFFF97316),
      iconBgColor: Color(0xFFFFF7ED),
      applyAction: JobApplyAction.whatsApp,
    ),
  ];
}
