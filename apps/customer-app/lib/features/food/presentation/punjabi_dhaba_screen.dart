import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/food_mock_data.dart';
import 'widgets/food_widgets.dart';

class PunjabiDhabaScreen extends StatefulWidget {
  const PunjabiDhabaScreen({
    super.key,
    this.restaurantId = 'punjabi-dhaba',
  });

  final String restaurantId;

  @override
  State<PunjabiDhabaScreen> createState() => _PunjabiDhabaScreenState();
}

class _PunjabiDhabaScreenState extends State<PunjabiDhabaScreen> {
  late String _selectedGuests;
  late String _selectedTimeSlot;

  @override
  void initState() {
    super.initState();
    final restaurant = FoodMockData.restaurantFor(widget.restaurantId);
    _selectedGuests = '${restaurant.guestOptions[1]}';
    _selectedTimeSlot = restaurant.timeSlots.first;
  }

  @override
  Widget build(BuildContext context) {
    final restaurant = FoodMockData.restaurantFor(widget.restaurantId);
    final gstAmount = (restaurant.foodTotalApprox * restaurant.gstPercent) ~/ 100;
    final guestOptions = restaurant.guestOptions
        .map((count) => count >= 6 ? '6+' : '$count')
        .toList();

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RestaurantCoverHeader(
                    imageUrl: restaurant.coverImageUrl,
                    onBack: () => context.pop(),
                  ),
                  RestaurantInfoHeader(restaurant: restaurant),
                  MenuHighlightsRow(items: restaurant.menuHighlights),
                  RestaurantBillEstimateCard(
                    foodTotal: restaurant.foodTotalApprox,
                    gstAmount: gstAmount,
                    serviceCharge: restaurant.serviceCharge,
                  ),
                  RestaurantOptionSection(
                    icon: Icons.people_outline_rounded,
                    title: 'Number of Guests',
                    options: guestOptions,
                    selected: _selectedGuests,
                    onSelected: (value) {
                      setState(() => _selectedGuests = value);
                    },
                  ),
                  RestaurantOptionSection(
                    icon: Icons.calendar_today_outlined,
                    title: 'Time Slot',
                    options: restaurant.timeSlots,
                    selected: _selectedTimeSlot,
                    onSelected: (value) {
                      setState(() => _selectedTimeSlot = value);
                    },
                  ),
                  VGapPx(24),
                ],
              ),
            ),
          ),
          RestaurantBookTableBar(
            onBook: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Table booked for $_selectedGuests guests at $_selectedTimeSlot',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
