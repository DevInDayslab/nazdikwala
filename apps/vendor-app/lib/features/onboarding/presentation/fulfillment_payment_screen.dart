import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/vendor_onboarding_provider.dart';
import '../domain/fulfillment_onboarding_config.dart';
import '../domain/onboarding_steps.dart';
import '../domain/vendor_business_category.dart';
import 'store_timings_screen.dart';
import 'widgets/upi_qr_upload_card.dart';

class FulfillmentPaymentScreen extends ConsumerStatefulWidget {
  const FulfillmentPaymentScreen({
    super.key,
    required this.vertical,
    required this.categoryId,
    this.shopName = 'Sharma General Store',
    this.customTypeLabel,
  });

  final BusinessCategory vertical;
  final String categoryId;
  final String shopName;
  final String? customTypeLabel;

  @override
  ConsumerState<FulfillmentPaymentScreen> createState() =>
      _FulfillmentPaymentScreenState();
}

class _FulfillmentPaymentScreenState
    extends ConsumerState<FulfillmentPaymentScreen> {
  late final FulfillmentOnboardingConfig _config;
  late OperatingModeOption _mode;
  late final TextEditingController _feeController;
  late final TextEditingController _upiController;
  String? _upiQrPath;

  @override
  void initState() {
    super.initState();
    _config = FulfillmentOnboardingConfig.forCategory(
      vertical: widget.vertical,
      categoryId: widget.categoryId,
    );
    _mode = _config.defaultMode;
    _feeController = TextEditingController();
    _upiController = TextEditingController();
    _upiQrPath = ref.read(vendorOnboardingDraftProvider).upiQrPath;
    _feeController.addListener(() => setState(() {}));
    _upiController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _feeController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  bool get _isUpiVerified => _isValidUpiId(_upiController.text);

  bool get _feeRequired => _config.showsFeeFor(_mode);

  bool get _isFeeValid =>
      !_feeRequired || isValidVendorFeeRupees(_feeController.text);

  bool get _canContinue => _isUpiVerified && _isFeeValid;

  static bool _isValidUpiId(String value) {
    final trimmed = value.trim();
    if (trimmed.length < 5 || !trimmed.contains('@')) return false;
    final parts = trimmed.split('@');
    if (parts.length != 2) return false;
    final handle = parts[0];
    final psp = parts[1];
    if (handle.isEmpty || psp.length < 2) return false;
    final valid = RegExp(r'^[a-zA-Z0-9.\-_]+$');
    return valid.hasMatch(handle) && valid.hasMatch(psp);
  }

  void _onContinue() {
    if (!_canContinue) return;
    final fee = _feeRequired
        ? double.parse(_feeController.text.trim())
        : 0.0;
    ref.read(vendorOnboardingDraftProvider.notifier).update(
          (draft) => draft.copyWith(
            shopName: widget.shopName,
            vertical: widget.vertical,
            categoryId: widget.categoryId,
            customCategoryLabel: widget.customTypeLabel,
            supportsDelivery:
                _mode == OperatingModeOption.primary && !_config.isService,
            supportsBooking: _config.isService,
            deliveryFee: fee,
            upiId: _upiController.text.trim(),
            upiQrPath: _upiQrPath,
            clearUpiQrPath: _upiQrPath == null,
          ),
        );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoreTimingsScreen(
          shopName: widget.shopName,
          launchCtaLabel: _config.launchCtaLabel,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final showFee = _config.showsFeeFor(_mode);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              VGapPx(16),
              Padding(
                padding: r.screenPadding,
                child: Row(
                  children: [
                    const _BackButton(),
                    HGapPx(12),
                    const Expanded(
                      child: _StepProgress(
                        currentStep: OnboardingSteps.fulfillment,
                        totalSteps: OnboardingSteps.total,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(28),
                      Text(
                        'How do you want to operate?',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(26),
                          fontWeight: FontWeight.w800,
                          color: AppColors.vendorDark,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),
                      VGapPx(28),
                      Text(
                        _config.modeSectionLabel,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(12),
                      _ModeSegmentedControl(
                        primaryLabel: _config.primaryModeLabel,
                        secondaryLabel: _config.secondaryModeLabel,
                        selected: _mode,
                        onChanged: (mode) => setState(() => _mode = mode),
                      ),
                      if (showFee) ...[
                        VGapPx(14),
                        _FeeField(
                          label: _config.feeLabel,
                          controller: _feeController,
                          showError: _feeController.text.trim().isNotEmpty &&
                              !_isFeeValid,
                        ),
                        VGapPx(8),
                        Text(
                          _feeController.text.trim().isEmpty
                              ? 'Required · enter 0 for free · max ₹$kMaxVendorFeeRupees'
                              : 'Max ₹$kMaxVendorFeeRupees',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(12),
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                      VGapPx(28),
                      Text(
                        'PAYMENT SETUP — 0% COMMISSION',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandOrange,
                          letterSpacing: 1.0,
                        ),
                      ),
                      VGapPx(12),
                      _UpiField(controller: _upiController),
                      VGapPx(10),
                      if (_upiController.text.trim().isEmpty)
                        const SizedBox.shrink()
                      else if (_isUpiVerified)
                        const _UpiStatus(
                          message: 'UPI verified',
                          color: AppColors.success,
                          icon: Icons.check_circle_rounded,
                        )
                      else
                        const _UpiStatus(
                          message: 'Enter a valid UPI ID (name@bank)',
                          color: AppColors.error,
                          icon: Icons.error_outline_rounded,
                        ),
                      VGapPx(16),
                      UpiQrUploadCard(
                        localPath: _upiQrPath,
                        onChanged: (path) => setState(() => _upiQrPath = path),
                      ),
                      VGapPx(24),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding,
                child: _LaunchButton(
                  label: 'Next',
                  enabled: _canContinue,
                  onPressed: _onContinue,
                ),
              ),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
      child: Tooltip(
        message: 'Back',
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(r.radiusSm),
            border: Border.all(color: AppColors.border),
          ),
          child: Icon(
            Icons.chevron_left_rounded,
            size: r.sp(22),
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({
    required this.currentStep,
    required this.totalSteps,
  });

  final int currentStep;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Text(
          'Step $currentStep of $totalSteps',
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        HGapPx(12),
        Expanded(
          child: Row(
            children: List.generate(totalSteps, (index) {
              final isActive = index < currentStep;
              return Expanded(
                child: Container(
                  height: r.rh(4),
                  margin: EdgeInsets.only(left: index == 0 ? 0 : r.rw(4)),
                  decoration: BoxDecoration(
                    color:
                        isActive ? AppColors.brandOrange : AppColors.border,
                    borderRadius: BorderRadius.circular(r.rw(4)),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({
    required this.primaryLabel,
    required this.secondaryLabel,
    required this.selected,
    required this.onChanged,
  });

  final String primaryLabel;
  final String secondaryLabel;
  final OperatingModeOption selected;
  final ValueChanged<OperatingModeOption> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(4)),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeChip(
              key: const Key('operating_mode_primary'),
              label: primaryLabel,
              selected: selected == OperatingModeOption.primary,
              onTap: () => onChanged(OperatingModeOption.primary),
            ),
          ),
          Expanded(
            child: _ModeChip(
              key: const Key('operating_mode_secondary'),
              label: secondaryLabel,
              selected: selected == OperatingModeOption.secondary,
              onTap: () => onChanged(OperatingModeOption.secondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    super.key,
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
        borderRadius: BorderRadius.circular(r.rw(11)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(10),
            vertical: r.rh(14),
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.vendorDark : Colors.transparent,
            borderRadius: BorderRadius.circular(r.rw(11)),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              height: 1.25,
              color: selected ? Colors.white : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _FeeField extends StatelessWidget {
  const _FeeField({
    required this.label,
    required this.controller,
    required this.showError,
  });

  final String label;
  final TextEditingController controller;
  final bool showError;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(16),
        vertical: r.rh(4),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(
          color: showError ? AppColors.error : AppColors.border,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(13.5),
                fontWeight: FontWeight.w600,
                color: AppColors.vendorDark,
              ),
            ),
          ),
          SizedBox(
            width: r.rw(84),
            child: TextField(
              key: const Key('fulfillment_fee_field'),
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.right,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(
                  kMaxVendorFeeRupees.toString().length,
                ),
                _MaxIntInputFormatter(kMaxVendorFeeRupees),
              ],
              style: GoogleFonts.inter(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w500,
                color: AppColors.vendorDark,
              ),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: '0',
                hintStyle: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
                prefixText: '₹',
                prefixStyle: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
                contentPadding: EdgeInsets.symmetric(vertical: r.rh(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MaxIntInputFormatter extends TextInputFormatter {
  const _MaxIntInputFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final parsed = int.tryParse(newValue.text);
    if (parsed == null || parsed > max) return oldValue;
    return newValue;
  }
}

class _UpiField extends StatelessWidget {
  const _UpiField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return TextField(
      key: const Key('upi_id_field'),
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      autocorrect: false,
      style: GoogleFonts.inter(
        fontSize: r.sp(15),
        fontWeight: FontWeight.w600,
        color: AppColors.vendorDark,
      ),
      decoration: InputDecoration(
        labelText: 'Your UPI ID',
        labelStyle: GoogleFonts.inter(
          fontSize: r.sp(13),
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
        ),
        hintText: 'nazdikwala@upi.com',
        hintStyle: GoogleFonts.inter(
          fontSize: r.sp(15),
          fontWeight: FontWeight.w500,
          color: AppColors.textMuted,
        ),
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: EdgeInsets.fromLTRB(
          r.rw(16),
          r.rh(18),
          r.rw(16),
          r.rh(14),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(14)),
          borderSide: const BorderSide(color: AppColors.border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(r.rw(14)),
          borderSide:
              const BorderSide(color: AppColors.vendorDark, width: 1.5),
        ),
      ),
    );
  }
}

class _UpiStatus extends StatelessWidget {
  const _UpiStatus({
    required this.message,
    required this.color,
    required this.icon,
  });

  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Icon(icon, size: r.sp(16), color: color),
        HGapPx(6),
        Text(
          message,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _LaunchButton extends StatelessWidget {
  const _LaunchButton({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        key: const Key('launch_store_button'),
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandOrange,
          disabledBackgroundColor:
              AppColors.brandOrange.withValues(alpha: 0.45),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white70,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}
