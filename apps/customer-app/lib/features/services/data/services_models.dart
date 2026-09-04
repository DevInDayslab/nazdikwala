import 'package:flutter/material.dart';

class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

class ServiceProvider {
  const ServiceProvider({
    required this.name,
    required this.rating,
    required this.reviewCount,
    required this.isAvailableToday,
    required this.imageColor,
    this.id = '',
    this.experienceYears,
    this.completedOrdersCount = 0,
    this.imageUrl,
    this.phone,
  });

  final String id;
  final String name;
  final double rating;
  final int reviewCount;
  final int? experienceYears;
  final int completedOrdersCount;
  final bool isAvailableToday;
  final Color imageColor;
  final String? imageUrl;
  final String? phone;
}

class ServicePricingItem {
  const ServicePricingItem({
    required this.serviceId,
    required this.label,
    required this.price,
  });

  final String serviceId;
  final String label;
  final int price;
}

class ServiceDateOption {
  const ServiceDateOption({
    required this.dayLabel,
    required this.dateLabel,
    required this.date,
  });

  final String dayLabel;
  final String dateLabel;
  final DateTime date;
}

class ServiceTimeSlot {
  const ServiceTimeSlot({
    required this.label,
    required this.isAvailable,
  });

  final String label;
  final bool isAvailable;
}
