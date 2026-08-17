import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/services_mock_data.dart';
import 'widgets/services_widgets.dart';

class UrbanServicesScreen extends StatefulWidget {
  const UrbanServicesScreen({super.key});

  @override
  State<UrbanServicesScreen> createState() => _UrbanServicesScreenState();
}

class _UrbanServicesScreenState extends State<UrbanServicesScreen> {
  String _selectedCategoryId = 'plumbers';
  late DateTime _selectedDate;
  String? _selectedTimeSlot = '4:00 PM';

  @override
  void initState() {
    super.initState();
    final dates = ServicesMockData.dateOptions();
    _selectedDate = dates.length > 1 ? dates[1].date : dates.first.date;
  }

  String _timeSlotTitle() {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final weekday = weekdays[_selectedDate.weekday - 1];
    final month = months[_selectedDate.month - 1];
    return 'Available Time Slots — $weekday, ${_selectedDate.day} $month';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final dates = ServicesMockData.dateOptions();

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.screenPadding.copyWith(top: r.rh(4), bottom: 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  HGapPx(8),
                  Text(
                    'Urban Services',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(20),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(12),
            ServiceCategoryChips(
              categories: ServicesMockData.categories,
              selectedId: _selectedCategoryId,
              onSelected: (id) => setState(() => _selectedCategoryId = id),
            ),
            VGapPx(14),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  const ServiceProviderCard(
                    provider: ServicesMockData.plumberProvider,
                  ),
                  VGapPx(16),
                  const ServicePricingList(
                    items: ServicesMockData.plumberPricing,
                  ),
                  VGapPx(20),
                  ServiceDatePicker(
                    dates: dates,
                    selectedDate: _selectedDate,
                    onSelected: (date) => setState(() => _selectedDate = date),
                  ),
                  VGapPx(20),
                  ServiceTimeSlotGrid(
                    title: _timeSlotTitle(),
                    slots: ServicesMockData.timeSlots,
                    selectedSlot: _selectedTimeSlot,
                    onSelected: (slot) {
                      setState(() => _selectedTimeSlot = slot);
                    },
                  ),
                  VGapPx(24),
                ],
              ),
            ),
            ServiceBookNowBar(
              onBook: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Service booking confirmed')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
