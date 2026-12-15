import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../dashboard/application/dashboard_provider.dart';
import '../../dashboard/domain/vendor_dashboard.dart';
import '../../vendor/application/vendor_profile_provider.dart';

/// Vendor-funded coupon + late-night clearance controls.
class OffersHappyHourScreen extends ConsumerStatefulWidget {
  const OffersHappyHourScreen({
    super.key,
    this.initialDiscountPercent = 15,
    this.initialMinOrderRupees = 200,
    this.initialLateNightClearanceEnabled = true,
    this.onBack,
    this.onCreateCoupon,
    this.onLateNightClearanceChanged,
    this.onSetCouponActive,
    this.onDeleteCoupon,
  });

  final int initialDiscountPercent;
  final int initialMinOrderRupees;
  final bool initialLateNightClearanceEnabled;
  final VoidCallback? onBack;
  final void Function(int discountPercent, int minOrderRupees)? onCreateCoupon;
  final ValueChanged<bool>? onLateNightClearanceChanged;
  final void Function(String couponId, bool isActive)? onSetCouponActive;
  final void Function(String couponId)? onDeleteCoupon;

  @override
  ConsumerState<OffersHappyHourScreen> createState() =>
      _OffersHappyHourScreenState();
}

class _OffersHappyHourScreenState extends ConsumerState<OffersHappyHourScreen> {
  late final TextEditingController _discountController;
  late final TextEditingController _minOrderController;
  late bool _lateNightClearanceEnabled;
  bool _lateNightInitialized = false;

  @override
  void initState() {
    super.initState();
    _discountController = TextEditingController(
      text: '${widget.initialDiscountPercent}',
    );
    _minOrderController = TextEditingController(
      text: '${widget.initialMinOrderRupees}',
    );
    _lateNightClearanceEnabled = widget.initialLateNightClearanceEnabled;
    _discountController.addListener(_onFormChanged);
    _minOrderController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _discountController
      ..removeListener(_onFormChanged)
      ..dispose();
    _minOrderController
      ..removeListener(_onFormChanged)
      ..dispose();
    super.dispose();
  }

  void _handleBack() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  int? get _discountPercent {
    final raw = _discountController.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  int? get _minOrderRupees {
    final raw = _minOrderController.text.trim();
    if (raw.isEmpty) return null;
    return int.tryParse(raw);
  }

  bool get _canCreateCoupon {
    final discount = _discountPercent;
    final minOrder = _minOrderRupees;
    return discount != null &&
        discount > 0 &&
        discount <= 100 &&
        minOrder != null &&
        minOrder >= 0;
  }

  Future<void> _createCoupon() async {
    if (!_canCreateCoupon) return;
    final discount = _discountPercent!;
    final minOrder = _minOrderRupees!;

    if (widget.onCreateCoupon != null) {
      widget.onCreateCoupon!(discount, minOrder);
      return;
    }

    try {
      if (AppConfig.useApi) {
        await createVendorCoupon(
          ref,
          discountPercent: discount,
          minOrderMinor: minOrder * 100,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$discount% off on orders ₹$minOrder+ created'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _setLateNightClearance(bool enabled) async {
    setState(() => _lateNightClearanceEnabled = enabled);
    widget.onLateNightClearanceChanged?.call(enabled);
    if (!AppConfig.useApi) return;
    try {
      await ref
          .read(vendorProfileProvider.notifier)
          .setLateNightClearance(enabled);
    } catch (error) {
      if (!mounted) return;
      setState(() => _lateNightClearanceEnabled = !enabled);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _confirmSetActive(VendorCoupon coupon, bool isActive) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isActive ? 'Activate coupon?' : 'Make coupon inactive?'),
        content: Text(
          isActive
              ? '${coupon.code} will work at checkout again.'
              : 'Customers will not be able to use ${coupon.code}. You can activate it later.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: Key(
              isActive
                  ? 'offers_coupon_activate_confirm'
                  : 'offers_coupon_inactive_confirm',
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(isActive ? 'Activate' : 'Make inactive'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _setCouponActive(coupon, isActive);
    }
  }

  Future<void> _confirmDelete(VendorCoupon coupon) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete coupon?'),
        content: Text(
          '${coupon.code} will be removed. If it has already been used, make it inactive instead.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('offers_coupon_delete_confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _deleteCoupon(coupon);
    }
  }

  Future<void> _setCouponActive(VendorCoupon coupon, bool isActive) async {
    if (widget.onSetCouponActive != null) {
      widget.onSetCouponActive!(coupon.id, isActive);
      return;
    }
    try {
      if (AppConfig.useApi) {
        await setVendorCouponActive(
          ref,
          couponId: coupon.id,
          isActive: isActive,
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isActive
                ? '${coupon.code} is active'
                : '${coupon.code} is inactive',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteCoupon(VendorCoupon coupon) async {
    if (widget.onDeleteCoupon != null) {
      widget.onDeleteCoupon!(coupon.id);
      return;
    }
    try {
      if (AppConfig.useApi) {
        await deleteVendorCoupon(ref, coupon.id);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${coupon.code} deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final profile = ref.watch(myVendorProvider).asData?.value;
    if (profile != null && !_lateNightInitialized) {
      _lateNightClearanceEnabled = profile.isLateNight;
      _lateNightInitialized = true;
    }
    final couponsAsync = ref.watch(vendorCouponsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
                child: Row(
                  children: [
                    _BackButton(onTap: _handleBack),
                    HGapPx(12),
                    Expanded(
                      child: Text(
                        'Offers & Happy Hour',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(20),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(8), bottom: r.rh(24)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'CREATE A COUPON',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _CouponField(
                              fieldKey: const Key('offers_discount_field'),
                              label: 'DISCOUNT %',
                              controller: _discountController,
                              suffixText: '%',
                              hintText: '15',
                            ),
                          ),
                          HGapPx(12),
                          Expanded(
                            child: _CouponField(
                              fieldKey: const Key('offers_min_order_field'),
                              label: 'MIN. ORDER (₹)',
                              controller: _minOrderController,
                              prefixText: '₹',
                              hintText: '200',
                            ),
                          ),
                        ],
                      ),
                      VGapPx(16),
                      SizedBox(
                        height: r.buttonHeight,
                        width: double.infinity,
                        child: ElevatedButton(
                          key: const Key('offers_create_coupon_button'),
                          onPressed: _canCreateCoupon ? _createCoupon : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.brandOrange,
                            disabledBackgroundColor: AppColors.brandOrange
                                .withValues(alpha: 0.45),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: Colors.white.withValues(
                              alpha: 0.85,
                            ),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(r.rw(14)),
                            ),
                          ),
                          child: Text(
                            'Create Coupon',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(16),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      VGapPx(20),
                      _LateNightClearanceCard(
                        enabled: _lateNightClearanceEnabled,
                        onChanged: _setLateNightClearance,
                      ),
                      VGapPx(24),
                      Text(
                        'YOUR COUPONS',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(12),
                      couponsAsync.when(
                        skipLoadingOnReload: true,
                        loading: () => const SkeletonListBody(
                          itemCount: 3,
                          showAvatar: false,
                          shrinkWrap: true,
                        ),
                        error: (error, _) => Text(
                          error.toString(),
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            color: AppColors.error,
                          ),
                        ),
                        data: (coupons) {
                          if (coupons.isEmpty) {
                            return Text(
                              'No coupons yet. Create one above.',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(13),
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            );
                          }
                          return Column(
                            children: [
                              for (var i = 0; i < coupons.length; i++) ...[
                                if (i > 0) VGapPx(10),
                                _CouponListTile(
                                  coupon: coupons[i],
                                  onSetActive: (isActive) =>
                                      _confirmSetActive(coupons[i], isActive),
                                  onDelete: () => _confirmDelete(coupons[i]),
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CouponListTile extends StatelessWidget {
  const _CouponListTile({
    required this.coupon,
    required this.onSetActive,
    required this.onDelete,
  });

  final VendorCoupon coupon;
  final ValueChanged<bool> onSetActive;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final minOrderRupees = (coupon.minOrderMinor / 100).round();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(16), r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      coupon.code,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      '${coupon.discountPercent}% off · min order ₹$minOrderRupees',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(10),
                  vertical: r.rh(4),
                ),
                decoration: BoxDecoration(
                  color: coupon.isActive
                      ? AppColors.successBg
                      : AppColors.errorBg,
                  borderRadius: BorderRadius.circular(r.rw(999)),
                ),
                child: Text(
                  coupon.isActive ? 'Active' : 'Inactive',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w700,
                    color: coupon.isActive
                        ? AppColors.success
                        : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: _CouponActionButton(
                  buttonKey: Key(
                    coupon.isActive
                        ? 'offers_coupon_inactive_${coupon.id}'
                        : 'offers_coupon_activate_${coupon.id}',
                  ),
                  label: coupon.isActive ? 'Deactivate' : 'Activate',
                  filled: !coupon.isActive,
                  onPressed: () => onSetActive(!coupon.isActive),
                ),
              ),
              HGapPx(8),
              Expanded(
                child: _CouponActionButton(
                  buttonKey: Key('offers_coupon_delete_${coupon.id}'),
                  label: 'Delete',
                  destructive: true,
                  onPressed: onDelete,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CouponActionButton extends StatelessWidget {
  const _CouponActionButton({
    required this.buttonKey,
    required this.label,
    required this.onPressed,
    this.filled = false,
    this.destructive = false,
  });

  final Key buttonKey;
  final String label;
  final VoidCallback onPressed;
  final bool filled;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(12));
    final labelStyle = GoogleFonts.inter(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w700,
    );

    if (filled) {
      return SizedBox(
        height: r.rh(40),
        child: ElevatedButton(
          key: buttonKey,
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.brandOrange,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: EdgeInsets.zero,
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: radius),
          ),
          child: Text(label, style: labelStyle),
        ),
      );
    }

    final color = destructive ? AppColors.error : AppColors.vendorDark;
    return SizedBox(
      height: r.rh(40),
      child: OutlinedButton(
        key: buttonKey,
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: destructive
              ? AppColors.errorBg
              : AppColors.background,
          side: BorderSide(
            color: destructive
                ? AppColors.error.withValues(alpha: 0.18)
                : AppColors.border,
          ),
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
        child: Text(label, style: labelStyle),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: const Color(0xFFEEF0F4),
      borderRadius: BorderRadius.circular(r.rw(12)),
      child: InkWell(
        key: const Key('offers_happy_hour_back'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(12)),
        child: SizedBox(
          width: r.rw(40),
          height: r.rw(40),
          child: Icon(
            LucideIcons.chevronLeft,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _CouponField extends StatelessWidget {
  const _CouponField({
    required this.fieldKey,
    required this.label,
    required this.controller,
    required this.hintText,
    this.prefixText,
    this.suffixText,
  });

  final Key fieldKey;
  final String label;
  final TextEditingController controller;
  final String hintText;
  final String? prefixText;
  final String? suffixText;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: AppColors.textMuted,
          ),
        ),
        VGapPx(8),
        TextField(
          key: fieldKey,
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(prefixText == null ? 3 : 6),
          ],
          style: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: hintText,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
            prefixText: prefixText,
            prefixStyle: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            suffixText: suffixText,
            suffixStyle: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
              borderSide: BorderSide(
                color: AppColors.border.withValues(alpha: 0.95),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.rw(12)),
              borderSide: const BorderSide(
                color: AppColors.vendorDark,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LateNightClearanceCard extends StatelessWidget {
  const _LateNightClearanceCard({
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(16)),
      decoration: BoxDecoration(
        color: AppColors.vendorDark,
        borderRadius: BorderRadius.circular(r.rw(16)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Late-Night Clearance',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                VGapPx(4),
                Text(
                  'Auto 30% off after 10:00 PM',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.vendorDarkTextMuted,
                  ),
                ),
              ],
            ),
          ),
          HGapPx(10),
          Switch.adaptive(
            key: const Key('offers_late_night_toggle'),
            value: enabled,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brandOrange,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: AppColors.vendorDarkCard,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}
