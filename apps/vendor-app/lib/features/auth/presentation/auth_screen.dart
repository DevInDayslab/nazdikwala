import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_logo.dart';
import '../application/auth_provider.dart';
import 'otp_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _phoneController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  bool _sending = false;
  String? _phoneError;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.replaceAll(RegExp(r'\s+'), '');
    if (phone.length != 10) {
      setState(() {
        _phoneError = 'Please enter a valid 10-digit number';
      });
      return;
    }

    setState(() {
      _sending = true;
      _phoneError = null;
    });
    try {
      final reqId = await requestVendorLoginOtp(ref, phone);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => OtpScreen(phone: phone, reqId: reqId),
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _phoneError = error.message);
    } on Object catch (error) {
      if (!mounted) return;
      final message = error is ApiException
          ? error.message
          : error.toString().replaceFirst('StateError: ', '').replaceFirst('Exception: ', '');
      setState(() => _phoneError = message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.vendorDark,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SafeArea(
              bottom: false,
              child: Padding(
                padding: r.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VGapPx(16),
                    AppLogo(fontSize: r.sp(22)),
                    VGapPx(8),
                    Text(
                      'VENDOR PARTNER',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        fontWeight: FontWeight.w700,
                        color: AppColors.vendorDarkTextMuted,
                        letterSpacing: 1.4,
                        height: 1.1,
                      ),
                    ),
                    VGapPx(28),
                    Text(
                      'Grow your local\nbusiness today.',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(32),
                        fontWeight: FontWeight.w800,
                        color: AppColors.vendorDarkText,
                        height: 1.18,
                        letterSpacing: -0.6,
                      ),
                    ),
                    VGapPx(14),
                    Text(
                      'List your shop, get discovered by customers nearby, and receive payments directly with zero commission.',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14.5),
                        fontWeight: FontWeight.w400,
                        color: AppColors.vendorDarkTextMuted,
                        height: 1.55,
                      ),
                    ),
                    VGapPx(28),
                  ],
                ),
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(r.rw(28)),
                  ),
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    r.screenPadding.horizontal / 2,
                    r.rh(28),
                    r.screenPadding.horizontal / 2,
                    bottomInset > 0 ? bottomInset + r.rh(12) : r.rh(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ENTER MOBILE NUMBER',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                          letterSpacing: 1.2,
                        ),
                      ),
                      VGapPx(12),
                      _PhoneInputRow(
                        r: r,
                        controller: _phoneController,
                        focusNode: _phoneFocusNode,
                        errorText: _phoneError,
                        onChanged: () {
                          if (_phoneError != null) {
                            setState(() => _phoneError = null);
                          }
                        },
                      ),
                      if (_phoneError != null) ...[
                        VGapPx(8),
                        Text(
                          _phoneError!,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w500,
                            color: AppColors.error,
                          ),
                        ),
                      ],
                      VGapPx(20),
                      _SendOtpButton(r: r, loading: _sending, onPressed: _sendOtp),
                      VGapPx(18),
                      Center(
                        child: Text.rich(
                          TextSpan(
                            style: GoogleFonts.inter(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                              height: 1.5,
                            ),
                            children: [
                              const TextSpan(
                                text:
                                    'By continuing you agree to the nazdikwala ',
                              ),
                              TextSpan(
                                text: 'Partner Terms',
                                style: GoogleFonts.inter(
                                  fontSize: r.sp(12),
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneInputRow extends StatelessWidget {
  const _PhoneInputRow({
    required this.r,
    required this.controller,
    required this.focusNode,
    this.errorText,
    this.onChanged,
  });

  final AppResponsive r;
  final TextEditingController controller;
  final FocusNode focusNode;
  final String? errorText;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    final borderColor = hasError ? AppColors.error : const Color(0xFFD1D5DB);

    return Container(
      height: r.rh(54),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(color: borderColor, width: hasError ? 2 : 1.2),
      ),
      child: Row(
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
            child: Text(
              AppConstants.countryCode,
              style: GoogleFonts.inter(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Container(
            width: 1,
            height: r.rh(28),
            color: AppColors.border,
          ),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: TextInputType.number,
              onChanged: (_) => onChanged?.call(),
              style: GoogleFonts.inter(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
                _PhoneNumberFormatter(),
              ],
              decoration: InputDecoration(
                hintText: '98765 43210',
                hintStyle: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  color: const Color(0xFF6B7280),
                  fontWeight: FontWeight.w600,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: r.rw(14),
                  vertical: 0,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SendOtpButton extends StatelessWidget {
  const _SendOtpButton({
    required this.r,
    required this.onPressed,
    this.loading = false,
  });

  final AppResponsive r;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brandOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.rw(12)),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        child: loading
            ? SizedBox(
                width: r.sp(22),
                height: r.sp(22),
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Send OTP'),
      ),
    );
  }
}

class _PhoneNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 10 ? digits.substring(0, 10) : digits;

    final buffer = StringBuffer();
    for (var i = 0; i < limited.length; i++) {
      if (i == 5) buffer.write(' ');
      buffer.write(limited[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
