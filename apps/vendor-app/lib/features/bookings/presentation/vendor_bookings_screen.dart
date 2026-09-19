import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../data/vendor_bookings_repository.dart';

final vendorBookingsRepositoryProvider = Provider<VendorBookingsRepository>((ref) {
  return VendorBookingsRepository(ref.watch(apiClientProvider));
});

final vendorTableBookingsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(vendorBookingsRepositoryProvider).listTableBookings();
});

final vendorServiceBookingsProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  return ref.watch(vendorBookingsRepositoryProvider).listServiceBookings();
});

class VendorBookingsScreen extends ConsumerStatefulWidget {
  const VendorBookingsScreen({super.key});

  @override
  ConsumerState<VendorBookingsScreen> createState() =>
      _VendorBookingsScreenState();
}

class _VendorBookingsScreenState extends ConsumerState<VendorBookingsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final Set<String> _updating = {};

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

  Future<void> _updateTableStatus(String bookingId, String status) async {
    setState(() => _updating.add(bookingId));
    try {
      await ref
          .read(vendorBookingsRepositoryProvider)
          .updateTableBookingStatus(bookingId: bookingId, status: status);
      ref.invalidate(vendorTableBookingsProvider);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update booking')),
      );
    } finally {
      if (mounted) setState(() => _updating.remove(bookingId));
    }
  }

  Future<void> _updateServiceStatus(String bookingId, String status) async {
    setState(() => _updating.add(bookingId));
    try {
      await ref
          .read(vendorBookingsRepositoryProvider)
          .updateServiceBookingStatus(bookingId: bookingId, status: status);
      ref.invalidate(vendorServiceBookingsProvider);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update booking')),
      );
    } finally {
      if (mounted) setState(() => _updating.remove(bookingId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final tableAsync = ref.watch(vendorTableBookingsProvider);
    final serviceAsync = ref.watch(vendorServiceBookingsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(LucideIcons.arrowLeft, size: r.sp(20)),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Bookings',
          style: GoogleFonts.inter(
            fontSize: r.sp(18),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Dining'),
            Tab(text: 'Services'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _BookingList(
            asyncValue: tableAsync,
            emptyMessage: 'No table bookings yet.',
            itemBuilder: (booking) => _TableBookingCard(
              booking: booking,
              busy: _updating.contains(booking['id'] as String? ?? ''),
              onConfirm: () => _updateTableStatus(
                booking['id'] as String,
                'CONFIRMED',
              ),
              onCancel: () => _updateTableStatus(
                booking['id'] as String,
                'CANCELLED',
              ),
              onComplete: () => _updateTableStatus(
                booking['id'] as String,
                'COMPLETED',
              ),
            ),
          ),
          _BookingList(
            asyncValue: serviceAsync,
            emptyMessage: 'No service bookings yet.',
            itemBuilder: (booking) => _ServiceBookingCard(
              booking: booking,
              busy: _updating.contains(booking['id'] as String? ?? ''),
              onConfirm: () => _updateServiceStatus(
                booking['id'] as String,
                'CONFIRMED',
              ),
              onCancel: () => _updateServiceStatus(
                booking['id'] as String,
                'CANCELLED',
              ),
              onSchedule: () => _updateServiceStatus(
                booking['id'] as String,
                'SCHEDULED',
              ),
              onComplete: () => _updateServiceStatus(
                booking['id'] as String,
                'COMPLETED',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({
    required this.asyncValue,
    required this.emptyMessage,
    required this.itemBuilder,
  });

  final AsyncValue<List<Map<String, dynamic>>> asyncValue;
  final String emptyMessage;
  final Widget Function(Map<String, dynamic> booking) itemBuilder;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return asyncValue.when(
      skipLoadingOnReload: true,
      loading: () => const SkeletonListBody(),
      error: (error, _) => Center(child: Text(error.toString())),
      data: (bookings) {
        if (bookings.isEmpty) {
          return Center(
            child: Text(
              emptyMessage,
              style: GoogleFonts.inter(color: AppColors.textMuted),
            ),
          );
        }
        return ListView.separated(
          padding: r.screenInsets(top: r.rh(16), bottom: r.rh(24)),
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
    required this.onConfirm,
    required this.onCancel,
    required this.onComplete,
  });

  final Map<String, dynamic> booking;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onComplete;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final status = booking['status'] as String? ?? 'REQUESTED';
    final canAct = status == 'REQUESTED' || status == 'CONFIRMED';

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${booking['guestCount'] ?? 1} guests',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
          VGapPx(4),
          Text(
            '${booking['bookingDate']} · ${booking['bookingTime']}',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              color: AppColors.textSecondary,
            ),
          ),
          if (booking['notes'] != null) ...[
            VGapPx(6),
            Text(
              booking['notes'] as String,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                color: AppColors.textMuted,
              ),
            ),
          ],
          VGapPx(8),
          Text(
            status,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          if (canAct) ...[
            VGapPx(12),
            Row(
              children: [
                if (status == 'REQUESTED')
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onConfirm,
                      child: const Text('Confirm'),
                    ),
                  ),
                if (status == 'REQUESTED') HGapPx(8),
                if (status == 'REQUESTED')
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onCancel,
                      child: const Text('Decline'),
                    ),
                  ),
                if (status == 'CONFIRMED')
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onComplete,
                      child: const Text('Mark completed'),
                    ),
                  ),
              ],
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
    required this.onConfirm,
    required this.onCancel,
    required this.onComplete,
    required this.onSchedule,
  });

  final Map<String, dynamic> booking;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onComplete;
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final status = booking['status'] as String? ?? 'REQUESTED';
    final canAct = status == 'REQUESTED' ||
        status == 'CONFIRMED' ||
        status == 'SCHEDULED';

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            booking['serviceName'] as String? ?? 'Service booking',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
          VGapPx(4),
          Text(
            '${booking['bookingDate']} · ${booking['bookingTime']}',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              color: AppColors.textSecondary,
            ),
          ),
          VGapPx(8),
          Text(
            status,
            style: GoogleFonts.inter(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          if (canAct) ...[
            VGapPx(12),
            Row(
              children: [
                if (status == 'REQUESTED')
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onConfirm,
                      child: const Text('Confirm'),
                    ),
                  ),
                if (status == 'REQUESTED') HGapPx(8),
                if (status == 'REQUESTED')
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : onCancel,
                      child: const Text('Decline'),
                    ),
                  ),
                if (status == 'CONFIRMED')
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onSchedule,
                      child: const Text('Mark scheduled'),
                    ),
                  ),
                if (status == 'CONFIRMED') HGapPx(8),
                if (status == 'CONFIRMED' || status == 'SCHEDULED')
                  Expanded(
                    child: FilledButton(
                      onPressed: busy ? null : onComplete,
                      child: const Text('Mark completed'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
