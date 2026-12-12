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
    ServiceCategory(id: 'cooks', label: 'Cooks', icon: LucideIcons.chefHat),
    ServiceCategory(id: 'salons', label: 'Salons', icon: LucideIcons.sparkles),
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
    phone: '+919812345678',
  );

  static const electricianProvider = ServiceProvider(
    name: 'Amit Electrical Works',
    rating: 4.7,
    reviewCount: 164,
    experienceYears: 8,
    isAvailableToday: true,
    imageColor: Color(0xFFCA8A04),
    imageUrl:
        'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=200&q=80',
  );

  static const tailorProvider = ServiceProvider(
    name: 'Neha Stitch Studio',
    rating: 4.9,
    reviewCount: 98,
    experienceYears: 6,
    isAvailableToday: false,
    imageColor: Color(0xFFDB2777),
    imageUrl:
        'https://images.unsplash.com/photo-1556905055-8f358a7a47b2?w=200&q=80',
  );

  static const cookProvider = ServiceProvider(
    name: 'HomeChef by Kavita',
    rating: 4.6,
    reviewCount: 141,
    experienceYears: 4,
    isAvailableToday: true,
    imageColor: Color(0xFFEA580C),
    imageUrl:
        'https://images.unsplash.com/photo-1556911220-e15b29be8c8f?w=200&q=80',
  );

  static const salonProvider = ServiceProvider(
    name: 'Glow & Go Salon',
    rating: 4.8,
    reviewCount: 256,
    experienceYears: 7,
    isAvailableToday: true,
    imageColor: Color(0xFF7C3AED),
    imageUrl:
        'https://images.unsplash.com/photo-1560066984-138dadb4c035?w=200&q=80',
  );

  static const plumberPricing = [
    ServicePricingItem(
      serviceId: 'mock-plumber-1',
      label: 'Tap repair',
      price: 150,
    ),
    ServicePricingItem(
      serviceId: 'mock-plumber-2',
      label: 'Pipe leakage fix',
      price: 350,
    ),
    ServicePricingItem(
      serviceId: 'mock-plumber-3',
      label: 'Full bathroom fitting',
      price: 1200,
    ),
  ];

  static const electricianPricing = [
    ServicePricingItem(
      serviceId: 'mock-electrician-1',
      label: 'Fan / light repair',
      price: 180,
    ),
    ServicePricingItem(
      serviceId: 'mock-electrician-2',
      label: 'Switchboard fix',
      price: 250,
    ),
    ServicePricingItem(
      serviceId: 'mock-electrician-3',
      label: 'Full home wiring check',
      price: 900,
    ),
  ];

  static const tailorPricing = [
    ServicePricingItem(
      serviceId: 'mock-tailor-1',
      label: 'Alteration',
      price: 120,
    ),
    ServicePricingItem(
      serviceId: 'mock-tailor-2',
      label: 'Blouse stitching',
      price: 450,
    ),
    ServicePricingItem(
      serviceId: 'mock-tailor-3',
      label: 'Custom suit',
      price: 1800,
    ),
  ];

  static const cookPricing = [
    ServicePricingItem(
      serviceId: 'mock-cook-1',
      label: 'One meal (4 people)',
      price: 600,
    ),
    ServicePricingItem(
      serviceId: 'mock-cook-2',
      label: 'Full day cooking',
      price: 1200,
    ),
    ServicePricingItem(
      serviceId: 'mock-cook-3',
      label: 'Party catering (10 people)',
      price: 2800,
    ),
  ];

  static const salonPricing = [
    ServicePricingItem(serviceId: 'mock-salon-1', label: 'Haircut', price: 250),
    ServicePricingItem(
      serviceId: 'mock-salon-2',
      label: 'Hair spa',
      price: 700,
    ),
    ServicePricingItem(
      serviceId: 'mock-salon-3',
      label: 'Bridal makeup',
      price: 3500,
    ),
  ];

  static ServiceProvider providerFor(String categoryId) {
    return switch (categoryId) {
      'electricians' => electricianProvider,
      'tailors' => tailorProvider,
      'cooks' => cookProvider,
      'salons' => salonProvider,
      _ => plumberProvider,
    };
  }

  static List<ServicePricingItem> pricingFor(String categoryId) {
    return switch (categoryId) {
      'electricians' => electricianPricing,
      'tailors' => tailorPricing,
      'cooks' => cookPricing,
      'salons' => salonPricing,
      _ => plumberPricing,
    };
  }

  static const weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static List<ServiceDateOption> dateOptions({DateTime? from}) {
    final today = from ?? DateTime.now();
    return List.generate(5, (index) {
      final date = today.add(Duration(days: index));
      return ServiceDateOption(
        dayLabel: weekdayLabels[date.weekday - 1],
        dateLabel: '${date.day}',
        date: date,
      );
    });
  }

  static const timeSlots = [
    ServiceTimeSlot(label: '10:00 AM', isAvailable: true),
    ServiceTimeSlot(label: '12:30 PM', isAvailable: true),
    ServiceTimeSlot(label: '4:00 PM', isAvailable: true),
    ServiceTimeSlot(label: '6:30 PM', isAvailable: true),
    ServiceTimeSlot(label: '7:00 PM', isAvailable: true),
    ServiceTimeSlot(label: '8:30 PM', isAvailable: true),
  ];
}
