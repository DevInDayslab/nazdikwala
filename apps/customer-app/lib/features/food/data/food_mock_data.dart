import 'package:flutter/material.dart';

import 'food_models.dart';

abstract final class FoodMockData {
  static const punjabiDhaba = RestaurantDetail(
    id: 'punjabi-dhaba',
    name: 'Punjabi Dhaba',
    rating: 4.5,
    reviewCountLabel: '1.2K',
    cuisine: 'North Indian',
    distance: '1.2 km',
    isOpen: true,
    coverImageUrl:
        'https://images.unsplash.com/photo-1419242902214-272b3f66ee7a?w=800&q=80',
    menuHighlights: [
      MenuHighlight(
        name: 'Butter Chicken',
        price: 320,
        imageColor: Color(0xFFDC2626),
        imageUrl:
            'https://images.unsplash.com/photo-1603894584373-5ac82b2ae398?w=400&q=80',
      ),
      MenuHighlight(
        name: 'Dal Makhani',
        price: 220,
        imageColor: Color(0xFF7C2D12),
        imageUrl:
            'https://images.unsplash.com/photo-1546833999-b9f581a1996d?w=400&q=80',
      ),
    ],
    foodTotalApprox: 800,
    gstPercent: 5,
    serviceCharge: 0,
    guestOptions: [2, 4, 6],
    timeSlots: ['8:00 PM', '8:30 PM'],
  );

  static RestaurantDetail? tryRestaurantFor(String id) {
    if (id == punjabiDhaba.id) {
      return punjabiDhaba;
    }
    return null;
  }

  static RestaurantDetail restaurantFor(String id) {
    final restaurant = tryRestaurantFor(id);
    if (restaurant == null) {
      throw ArgumentError('Unknown restaurant id: $id');
    }
    return restaurant;
  }
}
