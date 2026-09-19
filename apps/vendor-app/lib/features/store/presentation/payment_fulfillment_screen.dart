import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/media_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../onboarding/domain/fulfillment_onboarding_config.dart';
import '../../onboarding/presentation/widgets/upi_qr_upload_card.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/domain/vendor_profile.dart';

/// Post-onboarding payment and fulfillment settings for the Store tab.
class PaymentFulfillmentScreen extends ConsumerStatefulWidget {
  const PaymentFulfillmentScreen({super.key});

  @override
  ConsumerState<PaymentFulfillmentScreen> createState() =>
      _PaymentFulfillmentScreenState();
}

class _PaymentFulfillmentScreenState
    extends ConsumerState<PaymentFulfillmentScreen> {
  late final TextEditingController _feeController;
  late final TextEditingController _upiController;
  late bool _supportsDelivery;
  late bool _supportsBooking;
  bool _saving = false;
  bool _initialized = false;
  String? _upiQrLocalPath;
  String? _upiQrRemoteUrl;
  bool _upiQrRemoved = false;

  @override
  void initState() {
    super.initState();
    _feeController = TextEditingController();
    _upiController = TextEditingController();
    _supportsDelivery = true;
    _supportsBooking = false;
    _feeController.addListener(() => setState(() {}));
    _upiController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _feeController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  void _applyProfile(VendorProfile profile) {
    if (_initialized) return;
    _supportsDelivery = profile.supportsDelivery;
    _supportsBooking = profile.supportsBooking;
    final feeRupees = (profile.deliveryFeeMinor / 100).round();
    _feeController.text = '$feeRupees';
    _upiController.text = profile.paymentProfile?.upiId ?? '';
    _upiQrRemoteUrl = profile.paymentProfile?.upiQrUrl;
    _initialized = true;
  }

  bool get _isValidUpi {
    final trimmed = _upiController.text.trim();
    if (trimmed.length < 5 || !trimmed.contains('@')) return false;
    final parts = trimmed.split('@');
    if (parts.length != 2) return false;
    final valid = RegExp(r'^[a-zA-Z0-9.\-_]+$');
    return parts[0].isNotEmpty &&
        parts[1].length >= 2 &&
        valid.hasMatch(parts[0]) &&
        valid.hasMatch(parts[1]);
  }

  bool get _isFeeValid =>
      !_supportsDelivery || isValidVendorFeeRupees(_feeController.text);

  bool get _canSave => _isValidUpi && _isFeeValid && !_saving;

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    try {
      final fee = _supportsDelivery
          ? int.parse(_feeController.text.trim())
          : 0;
      if (AppConfig.useApi) {
        String? uploadedQr;
        final localQr = _upiQrLocalPath;
        if (localQr != null && localQr.isNotEmpty) {
          uploadedQr = await ref.read(mediaUploadServiceProvider).uploadImageFile(
                filePath: localQr,
                purpose: 'upi_qr',
              );
        }
        await ref.read(vendorProfileProvider.notifier).savePaymentFulfillment(
              supportsDelivery: _supportsDelivery,
              supportsBooking: _supportsBooking,
              deliveryFeeRupees: fee,
              upiId: _upiController.text.trim(),
              upiQrUrl: uploadedQr,
              clearUpiQr: uploadedQr == null && _upiQrRemoved,
            );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment and fulfillment settings saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).maybePop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final profileAsync = ref.watch(myVendorProvider);

    return profileAsync.when(
      skipLoadingOnReload: true,
      loading: () => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.maybePop(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    Expanded(
                      child: Text(
                        'Payment & Fulfillment',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(20),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Expanded(child: SkeletonListBody(showAvatar: false)),
            ],
          ),
        ),
      ),
      error: (error, _) => Scaffold(
        body: Center(child: Text(error.toString())),
      ),
      data: (profile) {
        if (profile != null) {
          _applyProfile(profile);
        } else if (!_initialized) {
          _initialized = true;
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.dark.copyWith(
            statusBarColor: Colors.transparent,
          ),
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: r.screenInsets(top: r.rh(8), bottom: r.rh(12)),
                    child: Row(
                      children: [
                        _BackButton(onTap: () => Navigator.maybePop(context)),
                        HGapPx(12),
                        Expanded(
                          child: Text(
                            'Payment & Fulfillment',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(20),
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: r.screenPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'FULFILLMENT',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: AppColors.textMuted,
                            ),
                          ),
                          VGapPx(12),
                          _ToggleCard(
                            title: 'Offer home delivery',
                            subtitle: 'Customers can order for delivery',
                            value: _supportsDelivery,
                            onChanged: (value) =>
                                setState(() => _supportsDelivery = value),
                          ),
                          if (_supportsDelivery) ...[
                            VGapPx(12),
                            _FeeField(controller: _feeController),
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
                          VGapPx(12),
                          _ToggleCard(
                            title: 'Advance booking',
                            subtitle: 'Let customers book ahead',
                            value: _supportsBooking,
                            onChanged: (value) =>
                                setState(() => _supportsBooking = value),
                          ),
                          VGapPx(24),
                          Text(
                            'PAYMENT — 0% COMMISSION',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                              color: AppColors.brandOrange,
                            ),
                          ),
                          VGapPx(12),
                          TextField(
                            key: const Key('payment_upi_field'),
                            controller: _upiController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(15),
                              fontWeight: FontWeight.w600,
                              color: AppColors.vendorDark,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Your UPI ID',
                              filled: true,
                              fillColor: AppColors.surface,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(r.rw(14)),
                                borderSide:
                                    const BorderSide(color: AppColors.border),
                              ),
                            ),
                          ),
                          VGapPx(8),
                          Text(
                            _isValidUpi
                                ? 'UPI ID looks valid'
                                : 'Enter a valid UPI ID (name@bank)',
                            style: GoogleFonts.inter(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w500,
                              color: _isValidUpi
                                  ? AppColors.success
                                  : AppColors.textSecondary,
                            ),
                          ),
                          VGapPx(16),
                          UpiQrUploadCard(
                            localPath: _upiQrLocalPath,
                            remoteUrl: _upiQrRemoved ? null : _upiQrRemoteUrl,
                            onChanged: (path) => setState(() {
                              _upiQrLocalPath = path;
                              _upiQrRemoved = path == null;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: r.screenPadding,
                    child: SizedBox(
                      width: double.infinity,
                      height: r.rh(54),
                      child: ElevatedButton(
                        key: const Key('payment_fulfillment_save'),
                        onPressed: _canSave ? _save : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.vendorDark,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppColors.vendorDark.withValues(alpha: 0.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(r.rw(14)),
                          ),
                        ),
                        child: _saving
                            ? SizedBox(
                                width: r.rw(22),
                                height: r.rw(22),
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Save Settings',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(16),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ),
                  VGapPx(20),
                ],
              ),
            ),
          ),
        );
      },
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

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brandOrange,
          ),
        ],
      ),
    );
  }
}

class _FeeField extends StatelessWidget {
  const _FeeField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(4)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Delivery fee',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w600,
                color: AppColors.vendorDark,
              ),
            ),
          ),
          SizedBox(
            width: r.rw(80),
            child: TextField(
              key: const Key('payment_delivery_fee_field'),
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
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: '0',
                prefixText: '₹',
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
