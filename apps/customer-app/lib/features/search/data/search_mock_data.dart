import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'search_models.dart';

abstract final class SearchMockData {
  static const query = 'O General 2 Ton Split AC';

  static const filters = [
    SearchFilterChipData(id: 'ton', label: '2 Ton'),
    SearchFilterChipData(id: 'type', label: 'Split AC'),
    SearchFilterChipData(id: 'tech', label: 'Inverter'),
  ];

  static const results = [
    SearchResultItem(
      name: 'O General 2 Ton Split AC',
      specification: 'Inverter · Copper Condenser',
      price: '₹47,499',
      sellerName: 'Shiv Electronics',
      sellerRating: 4.7,
      distance: '1.2 km',
      badge: SearchResultBadgeType.exactMatch,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-39a7252959d0?w=400&q=80',
    ),
    SearchResultItem(
      name: 'Daikin 2 Ton Split AC',
      specification: 'Inverter · Copper Condenser',
      price: '₹49,999',
      sellerName: 'Ravi Electronics',
      sellerRating: 4.5,
      distance: '1.5 km',
      badge: SearchResultBadgeType.topRatedSeller,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.airVent,
      imageUrl:
          'https://images.unsplash.com/photo-1585771724684-38269c663806?w=400&q=80',
    ),
  ];

  static const lockedRegion = SearchLockedRegionData(
    city: 'Indore',
    resultCount: 128,
    subtitle: 'More sellers, better prices nearby',
    unlockLabel: 'Unlock to see Indore & beyond',
  );
}
