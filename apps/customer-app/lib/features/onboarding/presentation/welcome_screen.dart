import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/legal/legal_document_screen.dart';
import '../../../core/network/api_client.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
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
  bool _isAppleLoading = false;
  String? _phoneError;
  bool _agreedToTerms = false;
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => LegalDocumentScreen.open(context, LegalDocument.terms);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => LegalDocumentScreen.open(context, LegalDocument.privacy);

  /// App Store 1.2: users must explicitly accept the terms (zero tolerance for
  /// objectionable content / abusive users) before creating an account.
  bool _requireTermsAgreement() {
    if (_agreedToTerms) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Please agree to the Terms & Privacy Policy to continue.',
        ),
      ),
    );
    return false;
  }

  bool get _isSocialLoading => _isGoogleLoading || _isAppleLoading;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_isSendingOtp || _isSocialLoading) return;
    if (!_requireTermsAgreement()) return;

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

  Future<void> _continueWithApple() async {
    if (_isSocialLoading || _isSendingOtp) return;
    if (!_requireTermsAgreement()) return;

    final phone = _phoneController.text.replaceAll(RegExp(r'\s+'), '');
    FocusScope.of(context).unfocus();
    setState(() {
      _isAppleLoading = true;
      _phoneError = null;
    });

    try {
      final apple = await signInWithAppleAccount(ref);
      if (apple == null) return;

      final session = await completeAppleLoginSession(
        ref,
        idToken: apple.idToken,
        phone: phone.length == 10 ? phone : null,
        displayName: apple.displayName,
        email: apple.email,
      );
      if (!mounted) return;

      final linkedPhone = phone.length == 10
          ? phone
          : _tenDigitPhoneOrNull(session.phone);
      if (linkedPhone != null) {
        ref.read(onboardingProvider.notifier).setPhoneNumber(linkedPhone);
      }

      await ref
          .read(onboardingProvider.notifier)
          .markAuthenticated(fullName: session.name ?? apple.displayName);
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
        setState(() => _isAppleLoading = false);
      }
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_isSocialLoading || _isSendingOtp) return;
    if (!_requireTermsAgreement()) return;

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

      await ref
          .read(onboardingProvider.notifier)
          .markAuthenticated(fullName: session.name ?? google.displayName);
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: AppColors.surface,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SizedBox.expand(
          child: DecoratedBox(
            decoration: const BoxDecoration(color: AppColors.surface),
            child: SafeArea(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: r.screenPadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const OnboardingBrandBar(),
                    VGapPx(8),
                    const Center(child: _HeroArt()),
                    VGapPx(8),
                    const OnboardingTitle(
                      title: 'Welcome to Gloxal',
                      subtitle: Text('Find shops, services and deals nearby.'),
                    ),
                    VGapPx(14),
                    const _HighlightsRow(),
                    VGapPx(16),
                    Text(
                      'Mobile Number',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.welcomeButton,
                      ),
                    ),
                    VGapPx(10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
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
                    VGapPx(16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            key: const Key('terms_agreement_checkbox'),
                            activeColor: AppColors.welcomeButton,
                            side: const BorderSide(
                              color: AppColors.welcomeButton,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            value: _agreedToTerms,
                            onChanged: (v) =>
                                setState(() => _agreedToTerms = v ?? false),
                          ),
                        ),
                        HGapPx(12),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              style: GoogleFonts.inter(
                                fontSize: r.sp(13),
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                              children: [
                                const TextSpan(text: 'I agree to the '),
                                TextSpan(
                                  text: 'Terms',
                                  recognizer: _termsTap,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(13),
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandOrange,
                                  ),
                                ),
                                const TextSpan(text: ' and '),
                                TextSpan(
                                  text: 'Privacy Policy',
                                  recognizer: _privacyTap,
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(13),
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.brandOrange,
                                  ),
                                ),
                                const TextSpan(text: '.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    VGapPx(12),
                    _SendOtpButton(
                      onPressed: _sendOtp,
                      isLoading: _isSendingOtp,
                    ),
                    VGapPx(12),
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
                    VGapPx(12),
                    _ContinueWithGoogleButton(
                      onPressed: _isAppleLoading || _isSendingOtp
                          ? null
                          : _continueWithGoogle,
                      isLoading: _isGoogleLoading,
                    ),
                    if (!kIsWeb && Platform.isIOS) ...[
                      VGapPx(12),
                      _ContinueWithAppleButton(
                        onPressed: _continueWithApple,
                        isLoading: _isAppleLoading,
                        enabled: !_isSendingOtp && !_isGoogleLoading,
                      ),
                    ],
                    VGapPx(24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroArt extends StatelessWidget {
  const _HeroArt();

  @override
  Widget build(BuildContext context) =>
      const OnboardingIllustration(asset: 'welcome_bag', size: 150);
}

class _HighlightsRow extends StatelessWidget {
  const _HighlightsRow();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    Widget chip(String asset, String label) => Expanded(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rh(4)),
        child: Column(
          children: [
            Image.asset(
              'assets/images/onboarding/$asset.png',
              width: r.sp(30),
              height: r.sp(30),
            ),
            SizedBox(height: r.rh(6)),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        chip('feat_shops', 'Local Shops'),
        SizedBox(width: r.rw(10)),
        chip('feat_delivery', 'Fast Delivery'),
        SizedBox(width: r.rw(10)),
        chip('feat_deals', 'Great Deals'),
      ],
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
    final height = r.rh(52);
    return ListenableBuilder(
      listenable: focusNode,
      builder: (context, _) {
        final hasError = errorText != null;
        final color = hasError
            ? AppColors.error
            : focusNode.hasFocus
            ? AppColors.welcomeButton
            : AppColors.inputBorder;
        return Container(
          height: height,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(height / 2),
            border: Border.all(
              color: color,
              width: hasError || focusNode.hasFocus ? 1.8 : 1.4,
            ),
          ),
          child: Row(
            children: [
              SizedBox(width: r.rw(18)),
              Text('🇮🇳', style: TextStyle(fontSize: r.sp(20))),
              SizedBox(width: r.rw(8)),
              Text(
                AppConstants.countryCode,
                style: GoogleFonts.inter(
                  fontSize: r.sp(16),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: r.sp(20),
                color: AppColors.textPrimary,
              ),
              SizedBox(width: r.rw(10)),
              Container(
                width: 1,
                height: height * 0.5,
                color: AppColors.inputBorder,
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => onChanged?.call(),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(16),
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
                      fontSize: r.sp(16),
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w400,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isCollapsed: true,
                    contentPadding: EdgeInsets.symmetric(horizontal: r.rw(14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SendOtpButton extends StatelessWidget {
  const _SendOtpButton({required this.onPressed, this.isLoading = false});

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.buttonHeight / 2);

    return Container(
      width: double.infinity,
      height: r.buttonHeight,
      decoration: BoxDecoration(
        borderRadius: radius,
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
          disabledBackgroundColor: AppColors.welcomeButton.withValues(
            alpha: 0.75,
          ),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(14),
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
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Get OTP'),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
      ),
    );
  }
}

class _ContinueWithAppleButton extends StatelessWidget {
  const _ContinueWithAppleButton({
    required this.onPressed,
    required this.isLoading,
    required this.enabled,
  });

  final VoidCallback onPressed;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.buttonHeight / 2);
    return SizedBox(
      width: double.infinity,
      height: r.buttonHeight,
      child: ElevatedButton(
        onPressed: enabled && !isLoading ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.black.withValues(alpha: 0.75),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(14),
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
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.apple, size: r.sp(27)),
                  SizedBox(width: r.rw(10)),
                  const Text('Continue with Apple'),
                ],
              ),
      ),
    );
  }
}

class _ContinueWithGoogleButton extends StatelessWidget {
  const _ContinueWithGoogleButton({
    required this.onPressed,
    this.isLoading = false,
  });

  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.buttonHeight / 2);

    return SizedBox(
      width: double.infinity,
      height: r.buttonHeight,
      child: OutlinedButton(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textPrimary,
          side: const BorderSide(color: AppColors.inputBorder, width: 1.5),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: GoogleFonts.inter(
            fontSize: r.sp(14),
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
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _GoogleGMark(size: r.sp(22)),
                  SizedBox(width: r.rw(10)),
                  const Text('Continue with Google'),
                ],
              ),
      ),
    );
  }
}

class _GoogleGMark extends StatelessWidget {
  const _GoogleGMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);

    canvas.drawPath(
      Path()
        ..moveTo(24, 9.5)
        ..relativeCubicTo(3.54, 0, 6.71, 1.22, 9.21, 3.6)
        ..relativeLineTo(6.85, -6.85)
        ..cubicTo(35.9, 2.38, 30.47, 0, 24, 0)
        ..cubicTo(14.62, 0, 6.51, 5.38, 2.56, 13.22)
        ..relativeLineTo(7.98, 6.19)
        ..cubicTo(12.43, 13.72, 17.74, 9.5, 24, 9.5)
        ..close(),
      Paint()..color = _red,
    );

    canvas.drawPath(
      Path()
        ..moveTo(46.98, 24.55)
        ..relativeCubicTo(0, -1.57, -0.15, -3.09, -0.38, -4.55)
        ..lineTo(24, 20)
        ..relativeLineTo(0, 8.51)
        ..relativeLineTo(12.8, 0)
        ..relativeCubicTo(-0.58, 2.96, -2.26, 5.48, -4.78, 7.18)
        ..relativeLineTo(7.73, 6)
        ..relativeCubicTo(4.51, -4.18, 7.09, -10.36, 7.09, -17.14)
        ..close(),
      Paint()..color = _blue,
    );

    canvas.drawPath(
      Path()
        ..moveTo(10.53, 28.59)
        ..relativeCubicTo(-0.48, -1.45, -0.76, -2.99, -0.76, -4.59)
        ..relativeCubicTo(0, -1.6, 0.27, -3.14, 0.76, -4.59)
        ..relativeLineTo(-7.97, -6.19)
        ..cubicTo(0.92, 16.46, 0, 20.12, 0, 24)
        ..relativeCubicTo(0, 3.88, 0.92, 7.54, 2.56, 10.78)
        ..relativeLineTo(7.97, -6.19)
        ..close(),
      Paint()..color = _yellow,
    );

    canvas.drawPath(
      Path()
        ..moveTo(24, 48)
        ..relativeCubicTo(6.48, 0, 11.93, -2.13, 15.89, -5.81)
        ..relativeLineTo(-7.73, -6)
        ..relativeCubicTo(-2.15, 1.45, -4.92, 2.3, -8.16, 2.3)
        ..relativeCubicTo(-6.26, 0, -11.57, -4.22, -13.47, -9.91)
        ..relativeLineTo(-7.98, 6.19)
        ..cubicTo(6.51, 42.62, 14.62, 48, 24, 48)
        ..close(),
      Paint()..color = _green,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
