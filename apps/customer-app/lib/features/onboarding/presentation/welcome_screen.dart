import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_logo.dart';
import '../../auth/application/auth_provider.dart';
import '../application/onboarding_provider.dart';
import '../application/startup_routing.dart';

class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  final _phoneController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  bool _isSendingOtp = false;
  bool _isGoogleLoading = false;
  String? _phoneError;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_isSendingOtp || _isGoogleLoading) return;

    final phone = _phoneController.text.replaceAll(RegExp(r'\s+'), '');
    if (phone.length != 10) {
      setState(() {
        _phoneError = 'Please enter a valid 10-digit number';
      });
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSendingOtp = true;
      _phoneError = null;
    });

    try {
      ref.read(onboardingProvider.notifier).setPhoneNumber(phone);

      if (AppConfig.useApi) {
        final reqId = await requestLoginOtp(
          ref,
          '${AppConstants.countryCode}$phone',
        );
        ref.read(onboardingProvider.notifier).setOtpRequestId(reqId);
      }

      if (!mounted) return;
      context.push(AppRoutes.otp);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _phoneError = error.message);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _phoneError = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isSendingOtp = false);
      }
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_isGoogleLoading || _isSendingOtp) return;

    final phone = _phoneController.text.replaceAll(RegExp(r'\s+'), '');
    FocusScope.of(context).unfocus();
    setState(() {
      _isGoogleLoading = true;
      _phoneError = null;
    });

    try {
      final google = await signInWithGoogleAccount(ref);
      if (google == null) return;

      final session = await completeGoogleLoginSession(
        ref,
        idToken: google.idToken,
        phone: phone.length == 10 ? phone : null,
        displayName: google.displayName,
        email: google.email,
      );
      if (!mounted) return;

      final linkedPhone = phone.length == 10
          ? phone
          : _tenDigitPhoneOrNull(session.phone);
      if (linkedPhone != null) {
        ref.read(onboardingProvider.notifier).setPhoneNumber(linkedPhone);
      }

      await ref.read(onboardingProvider.notifier).markAuthenticated(
            fullName: session.name ?? google.displayName,
          );
      if (!mounted) return;

      final accessToken = ref.read(tokenStorageProvider).accessTokenOrNull;
      context.go(
        resolvePostSplashLocation(
          onboarding: ref.read(onboardingProvider),
          accessToken: accessToken,
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _phoneError = error.message);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _phoneError = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isGoogleLoading = false);
      }
    }
  }

  String? _tenDigitPhoneOrNull(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      return digits.substring(2);
    }
    if (digits.length == 10) return digits;
    return null;
  }
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.welcomeBgTop,
              AppColors.welcomeBgBottom,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: r.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VGapPx(20),
                const AppLogo(sizeFraction: 0.154),
                VGapPx(28),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Welcome to Nazdikwala',
                    maxLines: 1,
                    softWrap: false,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(26),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.2,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                VGapPx(10),
                Text(
                  'Find shops, services and deals nearby. Enter your number to get started.',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
                VGapPx(32),
                Text(
                  'Mobile Number',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4B5563),
                  ),
                ),
                VGapPx(10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _CountryCodeBox(),
                    HGapPx(10),
                    Expanded(
                      child: _PhoneInputField(
                        controller: _phoneController,
                        focusNode: _phoneFocusNode,
                        errorText: _phoneError,
                        onChanged: () {
                          if (_phoneError != null) {
                            setState(() => _phoneError = null);
                          }
                        },
                      ),
                    ),
                  ],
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
                VGapPx(24),
                _SendOtpButton(
                  onPressed: _sendOtp,
                  isLoading: _isSendingOtp,
                ),
                VGapPx(16),
                Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: AppColors.border.withValues(alpha: 0.8),
                        thickness: 1,
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
                      child: Text(
                        'or',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(13),
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: AppColors.border.withValues(alpha: 0.8),
                        thickness: 1,
                      ),
                    ),
                  ],
                ),
                VGapPx(16),
                _ContinueWithGoogleButton(
                  onPressed: _continueWithGoogle,
                  isLoading: _isGoogleLoading,
                ),
                VGapPx(16),
                Center(
                  child: Text.rich(
                    TextSpan(
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(
                          text: 'By continuing, you agree to our ',
                        ),
                        TextSpan(
                          text: 'Terms',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w600,
                            color: AppColors.welcomeLink,
                          ),
                        ),
                        const TextSpan(text: ' & '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w600,
                            color: AppColors.welcomeLink,
                          ),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                VGapPx(24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CountryCodeBox extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      height: r.rh(54),
      padding: EdgeInsets.symmetric(horizontal: r.rw(12)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(color: AppColors.inputBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('🇮🇳', style: TextStyle(fontSize: r.sp(20))),
          HGapPx(6),
          Text(
            AppConstants.countryCode,
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PhoneInputField extends StatelessWidget {
  const _PhoneInputField({
    required this.controller,
    required this.focusNode,
    this.errorText,
    this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String? errorText;
  final VoidCallback? onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final borderRadius = BorderRadius.circular(r.radiusSm);
    final hasError = errorText != null;
    final borderColor = hasError ? AppColors.error : AppColors.welcomeButton;

    return SizedBox(
      height: r.rh(54),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.phone,
        onChanged: (_) => onChanged?.call(),
        style: GoogleFonts.inter(
          fontSize: r.sp(15),
          fontWeight: FontWeight.w500,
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
            color: AppColors.textMuted,
            fontWeight: FontWeight.w400,
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: EdgeInsets.symmetric(
            horizontal: r.rw(16),
            vertical: r.rh(16),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: borderColor,
              width: hasError ? 2 : 1.5,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: borderColor,
              width: 2,
            ),
          ),
          border: OutlineInputBorder(
            borderRadius: borderRadius,
            borderSide: BorderSide(
              color: borderColor,
              width: hasError ? 2 : 1.5,
            ),
          ),
        ),
      ),
    );
  }
}

class _SendOtpButton extends StatelessWidget {
  const _SendOtpButton({
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      height: r.rh(54),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusMd),
        boxShadow: [
          BoxShadow(
            color: AppColors.welcomeButton.withValues(alpha: 0.28),
            blurRadius: r.rw(16),
            offset: Offset(0, r.rh(6)),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.welcomeButton,
          foregroundColor: Colors.white,
          disabledBackgroundColor:
              AppColors.welcomeButton.withValues(alpha: 0.75),
          disabledForegroundColor: Colors.white,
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
        child: isLoading
            ? SizedBox(
                width: r.sp(22),
                height: r.sp(22),
                child: const CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Text('Send OTP'),
      ),
    );
  }
}

class _ContinueWithGoogleButton extends StatelessWidget {
  const _ContinueWithGoogleButton({
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.inputBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(16),
            fontWeight: FontWeight.w700,
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: r.sp(22),
                height: r.sp(22),
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.textPrimary,
                ),
              )
            : const Text('Continue with Google'),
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
