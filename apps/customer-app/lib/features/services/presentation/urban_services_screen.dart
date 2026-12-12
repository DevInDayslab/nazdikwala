import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../bookings/data/service_booking_repository.dart';
import '../../catalog/data/catalog_models.dart';
import '../../discovery/data/discovery_models.dart';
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
  String? _selectedVendorId;
  int _selectedPricingIndex = 0;
  late DateTime _selectedDate;
  String? _selectedTimeSlot = '4:00 PM';
  bool _booking = false;

  @override
  void initState() {
    super.initState();
    final dates = ServicesMockData.dateOptions();
    _selectedDate = dates.length > 1 ? dates[1].date : dates.first.date;
    Future.microtask(() => ref.read(geoLocationProvider.future));
  }

  String _dateLabel() {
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

  String _bookingDateIso() {
    final year = _selectedDate.year;
    final month = _selectedDate.month.toString().padLeft(2, '0');
    final day = _selectedDate.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void _selectCategory(String id) {
    setState(() {
      _selectedCategoryId = id;
      _selectedVendorId = null;
      _selectedPricingIndex = 0;
    });
  }

  Future<void> _bookService(ServicePricingItem selectedItem) async {
    if (selectedItem.serviceId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No services available to book yet')),
      );
      return;
    }
    if (_selectedTimeSlot == null || _selectedTimeSlot!.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select a time slot')));
      return;
    }

    if (!AppConfig.useApi) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${selectedItem.label} booked for ${_dateLabel()}'
            ' · $_selectedTimeSlot',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _booking = true);
    try {
      await ref
          .read(serviceBookingRepositoryProvider)
          .createBooking(
            serviceId: selectedItem.serviceId,
            bookingDate: _bookingDateIso(),
            bookingTime: _selectedTimeSlot!,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Booking requested for ${selectedItem.label} on ${_dateLabel()}'
            ' · $_selectedTimeSlot',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not book service. Sign in and try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _booking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final categoriesAsync = ref.watch(urbanServiceCategoriesProvider);
    final dates = ServicesMockData.dateOptions();
    final String resolvedCategoryId =
        _selectedCategoryId ??
        categoriesAsync.maybeWhen(
          data: (categories) =>
              categories.isNotEmpty ? categories.first.id : 'salons-grooming',
          orElse: () => 'salons-grooming',
        ) ??
        'salons-grooming';
    final vendorsAsync = ref.watch(
      urbanServiceVendorsProvider(resolvedCategoryId),
    );
    final vendors = vendorsAsync.maybeWhen(
      data: (list) => list,
      orElse: () => const <DiscoveryVendor>[],
    );
    final selectedVendorId =
        _selectedVendorId ?? (vendors.isNotEmpty ? vendors.first.id : null);
    final servicesAsync = selectedVendorId == null
        ? const AsyncValue.data(<CatalogServiceItem>[])
        : ref.watch(urbanVendorServicesProvider(selectedVendorId));
    final pricing = servicesAsync.maybeWhen(
      data: (services) => ServicesUiMapper.toPricingItems(services),
      orElse: () => const <ServicePricingItem>[],
    );
    final selectedItem = pricing.isNotEmpty
        ? pricing[_selectedPricingIndex.clamp(0, pricing.length - 1)]
        : const ServicePricingItem(serviceId: '', label: 'Service', price: 0);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.headerPadding(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppBackButton(),
                      SizedBox(width: r.headerBackGap),
                      Expanded(
                        child: Text(
                          'Urban Services',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(22),
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: r.rw(48)),
                    child: Text(
                      'Book trusted help nearby',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(16),
            categoriesAsync.when(
              skipLoadingOnReload: true,
              loading: () => Padding(
                padding: EdgeInsets.symmetric(horizontal: r.rw(16)),
                child: const SkeletonPulse(
                  child: SkeletonBar(height: 36, radius: 18),
                ),
              ),
              error: (_, _) => ServiceCategoryChips(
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
                    skipLoadingOnReload: true,
                    loading: () =>
                        const SkeletonListBody(itemCount: 4, shrinkWrap: true),
                    error: (_, _) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Unable to load service providers'),
                    ),
                    data: (vendors) {
                      if (vendors.isEmpty) {
                        return Padding(
                          padding: EdgeInsets.all(r.rw(24)),
                          child: Text(
                            'No verified providers in this category nearby yet.',
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(13),
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      }
                      return Column(
                        children: [
                          for (var i = 0; i < vendors.length; i++) ...[
                            if (i > 0) VGapPx(10),
                            ServiceProviderCard(
                              provider: ServicesUiMapper.toServiceProvider(
                                vendors[i],
                              ),
                              selected: vendors[i].id == selectedVendorId,
                              onTap: () {
                                setState(() {
                                  _selectedVendorId = vendors[i].id;
                                  _selectedPricingIndex = 0;
                                });
                              },
                              onCall: () => launchPhoneCall(
                                vendors[i].phone,
                                onError: (message) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  VGapPx(20),
                  if (pricing.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: r.rw(24)),
                      child: Text(
                        'Services will appear here when providers are available.',
                        style: GoogleFonts.figtree(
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
                    subtitle: _dateLabel(),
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
                if (_booking) return;
                _bookService(selectedItem);
              },
            ),
          ],
        ),
      ),
    );
  }
}
