import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'services_models.dart';

abstract final class ServicesMockData {
  static const categories = [
    ServiceCategory(
      id: 'plumbers',
      label: 'Plumbers',
      icon: LucideIcons.wrench,
    ),
    ServiceCategory(
      id: 'electricians',
      label: 'Electricians',
      icon: LucideIcons.zap,
    ),
    ServiceCategory(
      id: 'tailors',
      label: 'Tailors',
      icon: LucideIcons.scissors,
    ),
    ServiceCategory(
      id: 'cooks',
      label: 'Cooks',
      icon: LucideIcons.chefHat,
    ),
    ServiceCategory(
      id: 'salons',
      label: 'Salons',
      icon: LucideIcons.sparkles,
    ),
  ];

  static const plumberProvider = ServiceProvider(
    name: 'Ramesh Plumbing Services',
    rating: 4.8,
    reviewCount: 212,
    experienceYears: 5,
    isAvailableToday: true,
    imageColor: Color(0xFF64748B),
    imageUrl:
        'https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=200&q=80',
  );

  static const plumberPricing = [
    ServicePricingItem(label: 'Tap repair', price: 150),
    ServicePricingItem(label: 'Pipe leakage fix', price: 350),
    ServicePricingItem(label: 'Full bathroom fitting', price: 1200),
  ];

  static List<ServiceDateOption> dateOptions() {
    final today = DateTime.now();
    const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
    return List.generate(5, (index) {
      final date = today.add(Duration(days: index));
      final weekday = labels[date.weekday - 1];
      return ServiceDateOption(
        dayLabel: weekday,
        dateLabel: '${date.day}',
        date: date,
      );
    });
  }

  static const timeSlots = [
    ServiceTimeSlot(label: '10:00 AM', isAvailable: true),
    ServiceTimeSlot(label: '12:30 PM', isAvailable: false),
    ServiceTimeSlot(label: '4:00 PM', isAvailable: true),
    ServiceTimeSlot(label: '6:30 PM', isAvailable: true),
    ServiceTimeSlot(label: '7:00 PM', isAvailable: true),
    ServiceTimeSlot(label: '8:30 PM', isAvailable: true),
  ];
}
