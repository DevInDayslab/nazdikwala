import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/location/location_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../catalog/data/catalog_models.dart';
import '../application/urban_services_provider.dart';
import '../data/services_mock_data.dart';
import '../data/services_models.dart';
import 'widgets/services_widgets.dart';

class UrbanServicesScreen extends ConsumerStatefulWidget {
  const UrbanServicesScreen({super.key});

  @override
  ConsumerState<UrbanServicesScreen> createState() =>
      _UrbanServicesScreenState();
}

class _UrbanServicesScreenState extends ConsumerState<UrbanServicesScreen> {
  String? _selectedCategoryId;
  int _selectedPricingIndex = 0;
  late DateTime _selectedDate;
  String? _selectedTimeSlot = '4:00 PM';

  @override
  void initState() {
    super.initState();
    final dates = ServicesMockData.dateOptions();
    _selectedDate = dates.length > 1 ? dates[1].date : dates.first.date;
    Future.microtask(() => ref.read(geoLocationProvider.future));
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
    final categoriesAsync = ref.watch(urbanServiceCategoriesProvider);
    final dates = ServicesMockData.dateOptions();
    final String resolvedCategoryId = _selectedCategoryId ??
        categoriesAsync.maybeWhen(
          data: (categories) =>
              categories.isNotEmpty ? categories.first.id : 'salons-grooming',
          orElse: () => 'salons-grooming',
        ) ??
        'salons-grooming';
    final vendorsAsync = ref.watch(urbanServiceVendorsProvider(resolvedCategoryId));
    final vendorId = vendorsAsync.maybeWhen(
      data: (vendors) => vendors.isNotEmpty ? vendors.first.id : null,
      orElse: () => null,
    );
    final servicesAsync = vendorId == null
        ? const AsyncValue.data(<CatalogServiceItem>[])
        : ref.watch(urbanVendorServicesProvider(vendorId));
    final pricing = servicesAsync.maybeWhen(
      data: (services) => ServicesUiMapper.toPricingItems(services),
      orElse: () => const <ServicePricingItem>[],
    );
    final selectedItem = pricing.isNotEmpty
        ? pricing[_selectedPricingIndex.clamp(0, pricing.length - 1)]
        : const ServicePricingItem(label: 'Service', price: 0);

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
            categoriesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => ServiceCategoryChips(
                categories: ServicesMockData.categories,
                selectedId: resolvedCategoryId,
                onSelected: _selectCategory,
              ),
              data: (categories) => ServiceCategoryChips(
                categories: categories.isNotEmpty
                    ? categories
                    : ServicesMockData.categories,
                selectedId: resolvedCategoryId,
                onSelected: _selectCategory,
              ),
            ),
            VGapPx(16),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: r.rh(12)),
                children: [
                  vendorsAsync.when(
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (_, __) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Unable to load service providers'),
                    ),
                    data: (vendors) {
                      if (vendors.isEmpty) {
                        return Padding(
                          padding: EdgeInsets.all(r.rw(24)),
                          child: Text(
                            'No verified providers in this category nearby yet.',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      }
                      return ServiceProviderCard(
                        provider: ServicesUiMapper.toServiceProvider(
                          vendors.first,
                        ),
                        onCall: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Calling coming soon'),
                            ),
                          );
                        },
                      );
                    },
                  ),
                  VGapPx(20),
                  if (pricing.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: r.rw(24)),
                      child: Text(
                        'Services will appear here when providers are available.',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          color: AppColors.textSecondary,
                        ),
                      ),
                    )
                  else
                    ServicePricingList(
                      items: pricing,
                      selectedIndex: _selectedPricingIndex.clamp(
                        0,
                        pricing.length - 1,
                      ),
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
                if (pricing.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('No services available to book yet'),
                    ),
                  );
                  return;
                }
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
