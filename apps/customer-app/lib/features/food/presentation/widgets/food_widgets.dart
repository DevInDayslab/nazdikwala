import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../bookings/data/table_booking_repository.dart';
import '../../../cart/data/cart_formatters.dart';
import '../../data/food_models.dart';

const _defaultGuestOptions = [2, 4, 6];
const _defaultTimeSlots = [
  '12:00 PM',
  '1:00 PM',
  '7:00 PM',
  '8:00 PM',
  '9:00 PM',
];

Future<void> showShopTableBookingSheet({
  required BuildContext context,
  required String vendorId,
  required String shopName,
  int foodTotalApprox = 800,
  int gstPercent = 5,
  int serviceCharge = 0,
}) {
  final r = context.r;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (context) => ShopTableBookingSheet(
      vendorId: vendorId,
      shopName: shopName,
      foodTotalApprox: foodTotalApprox,
      gstPercent: gstPercent,
      serviceCharge: serviceCharge,
    ),
  );
}

Future<void> showRestaurantBookingSheet({
  required BuildContext context,
  required RestaurantDetail restaurant,
}) {
  final r = context.r;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (context) => RestaurantBookingSheet(restaurant: restaurant),
  );
}

class RestaurantBookingSheet extends ConsumerStatefulWidget {
  const RestaurantBookingSheet({super.key, required this.restaurant});

  final RestaurantDetail restaurant;

  @override
  ConsumerState<RestaurantBookingSheet> createState() =>
      _RestaurantBookingSheetState();
}

class _RestaurantBookingSheetState
    extends ConsumerState<RestaurantBookingSheet> {
  late String _selectedGuests;
  late String _selectedTimeSlot;

  @override
  void initState() {
    super.initState();
    final restaurant = widget.restaurant;
    final guests = restaurant.guestOptions;
    final preferred = guests.length > 1 ? guests[1] : guests.first;
    _selectedGuests = preferred >= 6 ? '6+' : '$preferred';
    _selectedTimeSlot = restaurant.timeSlots.first;
  }

  List<String> get _guestLabels {
    return widget.restaurant.guestOptions
        .map((count) => count >= 6 ? '6+' : '$count')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final restaurant = widget.restaurant;
    final gstAmount =
        (restaurant.foodTotalApprox * restaurant.gstPercent) ~/ 100;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(10),
          r.screenPadding.right,
          r.rh(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: r.rw(36),
                height: r.rh(4),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(r.rw(4)),
                ),
              ),
            ),
            VGapPx(16),
            Text(
              'Book a table',
              style: GoogleFonts.figtree(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(4),
            Text(
              restaurant.name,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            VGapPx(18),
            _OptionRow(
              icon: LucideIcons.users,
              title: 'Guests',
              options: _guestLabels,
              selected: _selectedGuests,
              onSelected: (value) => setState(() => _selectedGuests = value),
            ),
            VGapPx(16),
            _OptionRow(
              icon: LucideIcons.clock,
              title: 'Time',
              options: restaurant.timeSlots,
              selected: _selectedTimeSlot,
              onSelected: (value) => setState(() => _selectedTimeSlot = value),
            ),
            VGapPx(16),
            _BillEstimateCard(
              foodTotal: restaurant.foodTotalApprox,
              gstPercent: restaurant.gstPercent,
              gstAmount: gstAmount,
              serviceCharge: restaurant.serviceCharge,
            ),
            VGapPx(18),
            FilledButton(
              onPressed: () => _submitBooking(context, restaurant),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, r.rh(50)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              child: Text(
                'Book Table',
                style: GoogleFonts.figtree(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitBooking(
    BuildContext context,
    RestaurantDetail restaurant,
  ) async {
    final guestCount = _parseGuestCount(_selectedGuests);
    final estimatedMinor =
        (restaurant.foodTotalApprox +
            (restaurant.foodTotalApprox * restaurant.gstPercent ~/ 100) +
            restaurant.serviceCharge) *
        100;

    if (AppConfig.useApi) {
      try {
        await ref
            .read(tableBookingRepositoryProvider)
            .createBooking(
              vendorId: restaurant.id,
              bookingDate: _bookingDateIso(),
              bookingTime: _selectedTimeSlot,
              guestCount: guestCount,
              estimatedAmountMinor: estimatedMinor,
            );
        if (!context.mounted) return;
        Navigator.pop(context);
        _showBookingSnack(
          context,
          'Table booked for $_selectedGuests guests at $_selectedTimeSlot',
        );
      } on Object {
        if (!context.mounted) return;
        _showBookingSnack(
          context,
          'Could not complete booking. Sign in and try again.',
        );
      }
      return;
    }

    Navigator.pop(context);
    _showBookingSnack(
      context,
      'Table booked for $_selectedGuests guests at $_selectedTimeSlot',
    );
  }

  int _parseGuestCount(String label) {
    if (label == '6+') return 6;
    return int.tryParse(label) ?? 2;
  }

  String _bookingDateIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  void _showBookingSnack(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}

class ShopTableBookingSheet extends ConsumerStatefulWidget {
  const ShopTableBookingSheet({
    super.key,
    required this.vendorId,
    required this.shopName,
    required this.foodTotalApprox,
    required this.gstPercent,
    required this.serviceCharge,
  });

  final String vendorId;
  final String shopName;
  final int foodTotalApprox;
  final int gstPercent;
  final int serviceCharge;

  @override
  ConsumerState<ShopTableBookingSheet> createState() =>
      _ShopTableBookingSheetState();
}

class _ShopTableBookingSheetState extends ConsumerState<ShopTableBookingSheet> {
  late String _selectedGuests;
  late String _selectedTimeSlot;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _selectedGuests = '4';
    _selectedTimeSlot = _defaultTimeSlots[2];
  }

  List<String> get _guestLabels {
    return _defaultGuestOptions
        .map((count) => count >= 6 ? '6+' : '$count')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final gstAmount = (widget.foodTotalApprox * widget.gstPercent) ~/ 100;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          r.screenPadding.left,
          r.rh(10),
          r.screenPadding.right,
          r.rh(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: r.rw(36),
                height: r.rh(4),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(r.rw(4)),
                ),
              ),
            ),
            VGapPx(16),
            Text(
              'Book a table',
              style: GoogleFonts.figtree(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(4),
            Text(
              widget.shopName,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            VGapPx(18),
            _OptionRow(
              icon: LucideIcons.users,
              title: 'Guests',
              options: _guestLabels,
              selected: _selectedGuests,
              onSelected: (value) => setState(() => _selectedGuests = value),
            ),
            VGapPx(16),
            _OptionRow(
              icon: LucideIcons.clock,
              title: 'Time',
              options: _defaultTimeSlots,
              selected: _selectedTimeSlot,
              onSelected: (value) => setState(() => _selectedTimeSlot = value),
            ),
            VGapPx(16),
            _BillEstimateCard(
              foodTotal: widget.foodTotalApprox,
              gstPercent: widget.gstPercent,
              gstAmount: gstAmount,
              serviceCharge: widget.serviceCharge,
            ),
            VGapPx(18),
            FilledButton(
              onPressed: _submitting ? null : () => _submit(context),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, r.rh(50)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              child: _submitting
                  ? SizedBox(
                      width: r.rw(22),
                      height: r.rw(22),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Book Table',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(BuildContext context) async {
    setState(() => _submitting = true);
    final guestCount = _selectedGuests == '6+'
        ? 6
        : int.tryParse(_selectedGuests) ?? 2;
    final estimatedMinor =
        (widget.foodTotalApprox +
            (widget.foodTotalApprox * widget.gstPercent ~/ 100) +
            widget.serviceCharge) *
        100;
    final now = DateTime.now();
    final bookingDate =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';

    try {
      await ref
          .read(tableBookingRepositoryProvider)
          .createBooking(
            vendorId: widget.vendorId,
            bookingDate: bookingDate,
            bookingTime: _selectedTimeSlot,
            guestCount: guestCount,
            estimatedAmountMinor: estimatedMinor,
          );
      if (!context.mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Table booked for $_selectedGuests guests at $_selectedTimeSlot',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Object {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not complete booking. Sign in and try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String title;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: r.sp(15), color: AppColors.homeNavActive),
            HGapPx(8),
            Text(
              title,
              style: GoogleFonts.figtree(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        VGapPx(10),
        Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) HGapPx(8),
              Expanded(
                child: _ChoiceChip(
                  label: options[i],
                  selected: options[i] == selected,
                  onTap: () => onSelected(options[i]),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.symmetric(vertical: r.rh(12)),
          decoration: BoxDecoration(
            color: selected ? AppColors.homeNavActive : AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(
              color: selected ? AppColors.homeNavActive : AppColors.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BillEstimateCard extends StatelessWidget {
  const _BillEstimateCard({
    required this.foodTotal,
    required this.gstPercent,
    required this.gstAmount,
    required this.serviceCharge,
  });

  final int foodTotal;
  final int gstPercent;
  final int gstAmount;
  final int serviceCharge;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.homeBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill estimate',
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          _BillRow(
            label: 'Food total (approx.)',
            value: CartFormatters.inr(foodTotal),
          ),
          VGapPx(8),
          _BillRow(
            label: 'GST ($gstPercent%)',
            value: CartFormatters.inr(gstAmount),
          ),
          VGapPx(8),
          _BillRow(
            label: 'Service charge',
            value: serviceCharge == 0
                ? '₹0 · Not applicable'
                : CartFormatters.inr(serviceCharge),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
