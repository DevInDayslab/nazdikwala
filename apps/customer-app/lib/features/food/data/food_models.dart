import 'package:flutter/material.dart';

class MenuHighlight {
  const MenuHighlight({
    required this.name,
    required this.price,
    required this.imageColor,
    this.imageUrl,
  });

  final String name;
  final int price;
  final Color imageColor;
  final String? imageUrl;
}

class RestaurantDetail {
  const RestaurantDetail({
    required this.id,
    required this.name,
    required this.rating,
    required this.reviewCountLabel,
    required this.cuisine,
    required this.distance,
    required this.isOpen,
    required this.coverImageUrl,
    required this.menuHighlights,
    required this.foodTotalApprox,
    required this.gstPercent,
    required this.serviceCharge,
    required this.guestOptions,
    required this.timeSlots,
  });

  final String id;
  final String name;
  final double rating;
  final String reviewCountLabel;
  final String cuisine;
  final String distance;
  final bool isOpen;
  final String coverImageUrl;
  final List<MenuHighlight> menuHighlights;
  final int foodTotalApprox;
  final int gstPercent;
  final int serviceCharge;
  final List<int> guestOptions;
  final List<String> timeSlots;
}
