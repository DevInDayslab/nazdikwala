import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/utils/phone_launcher.dart';
import '../../../core/widgets/skeleton.dart';
import '../../bookings/data/service_booking_repository.dart';
import '../../discovery/data/discovery_models.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/urban_services_provider.dart';
import '../data/services_mock_data.dart';
import '../data/service_time_slots.dart';
import '../data/services_models.dart';
import 'widgets/services_widgets.dart';

/// One provider: pick a service, a date and a time, then book.
class ServiceDetailScreen extends ConsumerStatefulWidget {
  const ServiceDetailScreen({super.key, required this.vendor});

  final DiscoveryVendor vendor;

  @override
  ConsumerState<ServiceDetailScreen> createState() =>
      _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends ConsumerState<ServiceDetailScreen> {
  int _selectedPricingIndex = 0;
  late DateTime _selectedDate;
  String? _selectedTimeSlot;
  bool _booking = false;

  @override
  void initState() {
    super.initState();
    final dates = ServicesMockData.dateOptions();
    _selectedDate = dates.length > 1 ? dates[1].date : dates.first.date;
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

  Future<void> _bookService(
    ServicePricingItem selectedItem,
    String? time,
  ) async {
    if (selectedItem.serviceId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No services available to book yet')),
      );
      return;
    }
    if (time == null) {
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
            ' · $time',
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
            bookingTime: time,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Booking requested for ${selectedItem.label} on ${_dateLabel()}'
            ' · $time',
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
    final vendor = widget.vendor;
    final slots = serviceTimeSlots(
      date: _selectedDate,
      opensAt: vendor.opensAt,
      closesAt: vendor.openTill,
    );
    // Keep the pick while it is still offered, else take the first open time.
    final open = slots.where((slot) => slot.isAvailable).map((s) => s.label);
    final slot = open.contains(_selectedTimeSlot)
        ? _selectedTimeSlot
        : open.firstOrNull;
    final servicesAsync = ref.watch(urbanVendorServicesProvider(vendor.id));
    final pricing = servicesAsync.maybeWhen(
      data: ServicesUiMapper.toPricingItems,
      orElse: () => const <ServicePricingItem>[],
    );
    final index = pricing.isEmpty
        ? 0
        : _selectedPricingIndex.clamp(0, pricing.length - 1);

    return ProfileSubScreenScaffold(
      title: 'Book a service',
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(top: r.rh(8), bottom: r.rh(16)),
              children: [
                ServiceProviderCard(
                  provider: ServicesUiMapper.toServiceProvider(vendor),
                  onCall: () => launchPhoneCall(
                    vendor.phone,
                    onError: (message) => ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(message))),
                  ),
                ),
                VGapPx(20),
                ...servicesAsync.when(
                  skipLoadingOnReload: true,
                  loading: () => const [SkeletonListBody()],
                  error: (_, _) => [
                    ProfileEmptyState(
                      title: 'Could not load services',
                      subtitle: 'Check your connection and try again.',
                      icon: Icons.wifi_off_rounded,
                      actionLabel: 'Retry',
                      onAction: () => ref.invalidate(
                        urbanVendorServicesProvider(vendor.id),
                      ),
                    ),
                  ],
                  data: (_) => pricing.isEmpty
                      ? [
                          Padding(
                            padding: EdgeInsets.all(r.rw(24)),
                            child: Text(
                              'This provider has not listed any services yet.',
                              textAlign: TextAlign.center,
                              style: AppText.body(
                                context,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ]
                      : [
                          ServicePricingList(
                            items: pricing,
                            selectedIndex: index,
                            onSelected: (value) =>
                                setState(() => _selectedPricingIndex = value),
                          ),
                          VGapPx(22),
                          ServiceDatePicker(
                            dates: ServicesMockData.dateOptions(),
                            selectedDate: _selectedDate,
                            onSelected: (date) =>
                                setState(() => _selectedDate = date),
                          ),
                          VGapPx(22),
                          ServiceTimeSlotGrid(
                            subtitle: _dateLabel(),
                            slots: slots,
                            selectedSlot: slot,
                            onSelected: (value) =>
                                setState(() => _selectedTimeSlot = value),
                          ),
                        ],
                ),
              ],
            ),
          ),
          if (pricing.isNotEmpty)
            ServiceBookNowBar(
              serviceLabel: pricing[index].label,
              price: pricing[index].price,
              onBook: () {
                if (!_booking) _bookService(pricing[index], slot);
              },
            ),
        ],
      ),
    );
  }
}
