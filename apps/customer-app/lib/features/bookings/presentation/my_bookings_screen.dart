import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_back_button.dart';
import '../../../core/widgets/skeleton.dart';
import '../../profile/presentation/widgets/profile_widgets.dart';
import '../application/bookings_provider.dart';
import '../data/booking_models.dart';
import '../data/service_booking_repository.dart';
import '../data/table_booking_repository.dart';

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<String> _cancelling = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cancelTableBooking(TableBooking booking) async {
    setState(() => _cancelling.add(booking.id));
    try {
      await ref.read(tableBookingRepositoryProvider).cancelBooking(booking.id);
      ref.invalidate(customerTableBookingsProvider);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not cancel booking')));
    } finally {
      if (mounted) setState(() => _cancelling.remove(booking.id));
    }
  }

  Future<void> _cancelServiceBooking(ServiceBooking booking) async {
    setState(() => _cancelling.add(booking.id));
    try {
      await ref
          .read(serviceBookingRepositoryProvider)
          .cancelBooking(booking.id);
      ref.invalidate(customerServiceBookingsProvider);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not cancel booking')));
    } finally {
      if (mounted) setState(() => _cancelling.remove(booking.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    if (!AppConfig.useApi) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: r.headerPadding(),
                child: Row(
                  children: [
                    const AppBackButton(),
                    SizedBox(width: r.headerBackGap),
                    Expanded(
                      child: Text(
                        'My Bookings',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(22),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(
                child: Center(
                  child: Text('Bookings appear here when API mode is enabled.'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final tableAsync = ref.watch(customerTableBookingsProvider);
    final serviceAsync = ref.watch(customerServiceBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: r.headerPadding(),
              child: Row(
                children: [
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'My Bookings',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            VGapPx(12),
            Padding(
              padding: r.screenPadding,
              child: Container(
                height: r.rh(46),
                padding: EdgeInsets.all(r.rw(4)),
                decoration: BoxDecoration(
                  color: AppColors.navySoft,
                  borderRadius: BorderRadius.circular(r.rw(999)),
                ),
                child: TabBar(
                  controller: _tabController,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.navy,
                    borderRadius: BorderRadius.circular(r.rw(999)),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppColors.navy,
                  labelStyle: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                  ),
                  splashBorderRadius: BorderRadius.circular(r.rw(999)),
                  tabs: const [
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.utensils, size: 16),
                          SizedBox(width: 6),
                          Text('Dining'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(LucideIcons.wrench, size: 16),
                          SizedBox(width: 6),
                          Text('Services'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _BookingList<TableBooking>(
                    asyncValue: tableAsync,
                    emptyMessage: 'No table bookings yet',
                    emptySubtitle:
                        'Reserve a table at a nearby restaurant and it will show up here.',
                    emptyIcon: LucideIcons.utensils,
                    itemBuilder: (booking) => _TableBookingCard(
                      booking: booking,
                      busy: _cancelling.contains(booking.id),
                      onCancel: booking.canCancel
                          ? () => _cancelTableBooking(booking)
                          : null,
                    ),
                  ),
                  _BookingList<ServiceBooking>(
                    asyncValue: serviceAsync,
                    emptyMessage: 'No service bookings yet',
                    emptySubtitle:
                        'Book a salon, repair or other local service to see it here.',
                    emptyIcon: LucideIcons.calendarCheck,
                    itemBuilder: (booking) => _ServiceBookingCard(
                      booking: booking,
                      busy: _cancelling.contains(booking.id),
                      onCancel: booking.canCancel
                          ? () => _cancelServiceBooking(booking)
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingList<T> extends StatelessWidget {
  const _BookingList({
    required this.asyncValue,
    required this.emptyMessage,
    required this.emptySubtitle,
    required this.emptyIcon,
    required this.itemBuilder,
  });

  final AsyncValue<List<T>> asyncValue;
  final String emptyMessage;
  final String emptySubtitle;
  final IconData emptyIcon;
  final Widget Function(T booking) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return asyncValue.when(
      skipLoadingOnReload: true,
      loading: () => const SkeletonListBody(),
      error: (error, _) => const ProfileEmptyState(
        icon: LucideIcons.wifiOff,
        title: 'Could not load bookings',
        subtitle: 'Check your connection and pull down to try again.',
      ),
      data: (bookings) {
        if (bookings.isEmpty) {
          return ProfileEmptyState(
            icon: emptyIcon,
            title: emptyMessage,
            subtitle: emptySubtitle,
          );
        }
        return ListView.separated(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            top: r.rh(16),
            bottom: r.rh(24),
            left: r.screenPadding.left,
            right: r.screenPadding.right,
          ),
          itemCount: bookings.length,
          separatorBuilder: (_, _) => VGapPx(12),
          itemBuilder: (context, index) => itemBuilder(bookings[index]),
        );
      },
    );
  }
}

class _TableBookingCard extends StatelessWidget {
  const _TableBookingCard({
    required this.booking,
    required this.busy,
    this.onCancel,
  });

  final TableBooking booking;
  final bool busy;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.utensils,
                size: r.sp(18),
                color: AppColors.categoryFood,
              ),
              HGapPx(8),
              Expanded(
                child: Text(
                  booking.vendorName ?? 'Restaurant',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusChip(status: booking.status),
            ],
          ),
          VGapPx(8),
          Text(
            '${booking.guestCount} guests · ${booking.bookingDate} · ${booking.bookingTime}',
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              color: AppColors.textSecondary,
            ),
          ),
          if (onCancel != null) ...[
            VGapPx(12),
            OutlinedButton(
              onPressed: busy ? null : onCancel,
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Cancel booking'),
            ),
          ],
        ],
      ),
    );
  }
}

class _ServiceBookingCard extends StatelessWidget {
  const _ServiceBookingCard({
    required this.booking,
    required this.busy,
    this.onCancel,
  });

  final ServiceBooking booking;
  final bool busy;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.sparkles,
                size: r.sp(18),
                color: AppColors.categoryServices,
              ),
              HGapPx(8),
              Expanded(
                child: Text(
                  booking.serviceName ?? 'Service',
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _StatusChip(status: booking.status),
            ],
          ),
          VGapPx(4),
          if (booking.vendorName != null)
            Text(
              booking.vendorName!,
              style: GoogleFonts.figtree(
                fontSize: r.sp(12),
                color: AppColors.textMuted,
              ),
            ),
          VGapPx(8),
          Text(
            '${booking.bookingDate} · ${booking.bookingTime}',
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              color: AppColors.textSecondary,
            ),
          ),
          if (onCancel != null) ...[
            VGapPx(12),
            OutlinedButton(
              onPressed: busy ? null : onCancel,
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Cancel booking'),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final color = switch (status) {
      'CONFIRMED' || 'COMPLETED' => AppColors.success,
      'CANCELLED' || 'NO_SHOW' => AppColors.error,
      _ => AppColors.homeNavActive,
    };

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(r.rw(999)),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: GoogleFonts.figtree(
          fontSize: r.sp(11),
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
