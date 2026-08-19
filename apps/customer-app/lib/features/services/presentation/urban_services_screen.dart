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
  int _selectedPricingIndex = 0;
  late DateTime _selectedDate;
  String? _selectedTimeSlot = '4:00 PM';

  @override
  void initState() {
    super.initState();
    final dates = ServicesMockData.dateOptions();
    _selectedDate = dates.length > 1 ? dates[1].date : dates.first.date;
  }

  String _timeSubtitle() {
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
    return '$weekday, ${_selectedDate.day} $month';
  }

  void _selectCategory(String id) {
    setState(() {
      _selectedCategoryId = id;
      _selectedPricingIndex = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final dates = ServicesMockData.dateOptions();
    final pricing = ServicesMockData.pricingFor(_selectedCategoryId);
    final selectedItem = pricing[_selectedPricingIndex];

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(4),
                r.rh(8),
                r.screenPadding.right,
                0,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    style: IconButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size(r.rw(40), r.rw(40)),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  HGapPx(8),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: r.rh(8)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Urban Services',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(22),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              height: 1.15,
                            ),
                          ),
                          VGapPx(2),
                          Text(
                            'Book trusted help nearby',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            ServiceCategoryChips(
              categories: ServicesMockData.categories,
              selectedId: _selectedCategoryId,
              onSelected: _selectCategory,
            ),
            VGapPx(16),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: r.rh(12)),
                children: [
                  ServiceProviderCard(
                    provider: ServicesMockData.providerFor(_selectedCategoryId),
                    onCall: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Calling coming soon')),
                      );
                    },
                  ),
                  VGapPx(20),
                  ServicePricingList(
                    items: pricing,
                    selectedIndex: _selectedPricingIndex,
                    onSelected: (index) {
                      setState(() => _selectedPricingIndex = index);
                    },
                  ),
                  VGapPx(22),
                  ServiceDatePicker(
                    dates: dates,
                    selectedDate: _selectedDate,
                    onSelected: (date) => setState(() => _selectedDate = date),
                  ),
                  VGapPx(22),
                  ServiceTimeSlotGrid(
                    subtitle: _timeSubtitle(),
                    slots: ServicesMockData.timeSlots,
                    selectedSlot: _selectedTimeSlot,
                    onSelected: (slot) {
                      setState(() => _selectedTimeSlot = slot);
                    },
                  ),
                  VGapPx(16),
                ],
              ),
            ),
            ServiceBookNowBar(
              serviceLabel: selectedItem.label,
              price: selectedItem.price,
              onBook: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${selectedItem.label} booked for ${_timeSubtitle()}'
                      '${_selectedTimeSlot != null ? ' · $_selectedTimeSlot' : ''}',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
