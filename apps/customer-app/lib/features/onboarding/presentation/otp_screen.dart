import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_auth/smart_auth.dart';

import '../../../core/auth/account_disabled.dart';
import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/onboarding_widgets.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/application/auth_provider.dart';
import '../application/onboarding_provider.dart';
import '../application/startup_routing.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _otpLength = AppConstants.otpLength;

  final _codeController = TextEditingController();
  final _codeFocusNode = FocusNode();
  int _secondsRemaining = 30;
  Timer? _timer;
  String? _errorMessage;
  bool _isVerifying = false;
  bool _isResending = false;

  /// iOS offers the code above the keyboard by itself; Android needs the SMS
  /// User Consent prompt (no SMS permission).
  final _smsAuth = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? SmartAuth.instance
      : null;

  @override
  void initState() {
    super.initState();
    _startTimer();
    unawaited(_listenForSms());
    _codeFocusNode.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _codeFocusNode.requestFocus();
    });
  }

  Future<void> _listenForSms() async {
    final smsAuth = _smsAuth;
    if (smsAuth == null) return;
    final result = await smsAuth.getSmsWithUserConsentApi(
      matcher: r'\d{$_otpLength}',
    );
    final code = result.data?.code;
    if (!mounted || code == null || code.length != _otpLength) return;
    _codeController.text = code;
    _onCodeChanged(code);
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        timer.cancel();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    unawaited(_smsAuth?.removeUserConsentApiListener());
    _codeController.dispose();
    _codeFocusNode.dispose();
    super.dispose();
  }

  String get _otp => _codeController.text;

  void _clearOtp() {
    _codeController.clear();
    setState(() => _errorMessage = null);
    _codeFocusNode.requestFocus();
  }

  void _onCodeChanged(String value) {
    setState(() => _errorMessage = null);
    if (value.length == _otpLength) _verifyOtp();
  }

  Future<void> _verifyOtp() async {
    if (_isVerifying) return;

    final phone = ref.read(onboardingProvider).phoneNumber;
    final reqId = ref.read(onboardingProvider).otpRequestId;
    if (phone.length != 10) {
      setState(() {
        _errorMessage = 'Phone number missing. Please go back and try again.';
      });
      return;
    }
    if (reqId.isEmpty) {
      setState(() {
        _errorMessage = 'OTP session expired. Please go back and try again.';
      });
      return;
    }

    final fullPhone = '${AppConstants.countryCode}$phone';

    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final session = AppConfig.useApi
          ? await verifyLoginOtpAndCreateSession(
              ref,
              phone: fullPhone,
              reqId: reqId,
              otp: _otp,
            )
          : null;

      if (AppConfig.useApi && session == null) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Invalid OTP. Please try again.';
        });
        return;
      }

      await ref
          .read(onboardingProvider.notifier)
          .markAuthenticated(fullName: session?.name);
      if (!mounted) return;
      final accessToken = ref.read(tokenStorageProvider).accessTokenOrNull;
      context.go(
        resolvePostSplashLocation(
          onboarding: ref.read(onboardingProvider),
          accessToken: accessToken,
        ),
      );
    } on Object catch (error) {
      if (!mounted) return;
      if (isAccountDisabledError(error)) {
        final message = error is ApiException ? error.message : null;
        navigateToAccountDisabled(context, message: message);
        return;
      }
      setState(() {
        _errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isVerifying = false);
      }
    }
  }

  Future<void> _resendOtp() async {
    if (_isResending || _secondsRemaining > 0) return;

    final reqId = ref.read(onboardingProvider).otpRequestId;
    final phone = ref.read(onboardingProvider).phoneNumber;
    if (phone.length != 10) {
      setState(() {
        _errorMessage = 'Phone number missing. Please go back and try again.';
      });
      return;
    }
    if (reqId.isEmpty) {
      setState(() {
        _errorMessage = 'OTP session expired. Please go back and try again.';
      });
      return;
    }

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final newReqId = await resendLoginOtp(ref, reqId);
      ref.read(onboardingProvider.notifier).setOtpRequestId(newReqId);
      _clearOtp();
      _startTimer();
      await _smsAuth?.removeUserConsentApiListener();
      unawaited(_listenForSms());
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = error
            .toString()
            .replaceFirst('Exception: ', '')
            .replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final phone = ref.watch(onboardingProvider).phoneNumber;
    final formattedPhone =
        '${AppConstants.countryCode} ${phone.substring(0, 5)} ${phone.substring(5)}';

    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: GestureDetector(
        // Tap anywhere outside the code boxes to dismiss the keyboard.
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Column(
            children: [
              OnboardingHeader(
                currentStep: 0,
                totalSteps: 0,
                onBack: () => context.pop(),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: r.screenPadding,
                  physics: const ClampingScrollPhysics(),
                  clipBehavior: Clip.none,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VGapPx(12),
                      // Hidden while typing so the code boxes and button fit
                      // above the keyboard without scrolling.
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        child: keyboardOpen
                            ? const SizedBox(width: double.infinity)
                            : const Center(
                                child: OnboardingIllustration(
                                  asset: 'verify_phone',
                                ),
                              ),
                      ),
                      VGapPx(16),
                      const Center(
                        child: OnboardingTitle(title: 'Verify your number'),
                      ),
                      VGapPx(10),
                      Center(
                        child: Text.rich(
                          textAlign: TextAlign.center,
                          TextSpan(
                            style: r.bodyLarge,
                            children: [
                              TextSpan(
                                text:
                                    "We've sent a $_otpLength-digit code to\n",
                              ),
                              TextSpan(
                                text: formattedPhone,
                                style: r.bodyLarge.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      VGapPx(32),
                      _CodeBoxes(
                        controller: _codeController,
                        focusNode: _codeFocusNode,
                        hasError: _errorMessage != null,
                        onChanged: _onCodeChanged,
                      ),
                      if (_errorMessage != null) ...[
                        VGapPx(14),
                        _OtpError(
                          message: _friendlyError(_errorMessage!),
                          onClear: _clearOtp,
                        ),
                      ],
                      VGapPx(20),
                      Center(
                        child: _secondsRemaining > 0
                            ? Text.rich(
                                TextSpan(
                                  style: r.bodyMedium,
                                  children: [
                                    const TextSpan(text: 'Resend code in '),
                                    TextSpan(
                                      text:
                                          '00:${_secondsRemaining.toString().padLeft(2, '0')}',
                                      style: r.bodyMedium.copyWith(
                                        color: AppColors.orange,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : TextButton(
                                onPressed: _isResending ? null : _resendOtp,
                                child: _isResending
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('Resend code'),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: r.screenPadding.copyWith(
                  top: r.rh(20),
                  bottom: r.rh(16),
                ),
                child: Column(
                  children: [
                    PrimaryButton(
                      label: 'Verify & Continue',
                      trailingIcon: Icons.arrow_forward_rounded,
                      pill: true,
                      onPressed: _otp.length == _otpLength && !_isVerifying
                          ? _verifyOtp
                          : null,
                      isLoading: _isVerifying,
                    ),
                    VGapPx(16),
                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: r.iconSm,
                            color: AppColors.success,
                          ),
                          HGapPx(6),
                          Text(
                            'Your number is safe with us',
                            style: r.labelMedium.copyWith(
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Six digit boxes drawn over one invisible text field, so the on-screen
/// keyboard's backspace, paste and code autofill all work as in any field.
/// MSG91's own wording ("invalid otp") is not fit to show as it is.
String _friendlyError(String raw) {
  final text = raw.trim();
  final lower = text.toLowerCase();
  if (lower.contains('otp') && lower.contains('expired')) {
    return 'That code has expired. Request a new one.';
  }
  if (lower.contains('otp') &&
      (lower.contains('invalid') ||
          lower.contains('incorrect') ||
          lower.contains('match'))) {
    return "That code isn't right. Check the SMS and try again.";
  }
  return text.isEmpty
      ? 'Something went wrong. Please try again.'
      : '${text[0].toUpperCase()}${text.substring(1)}';
}

/// Soft error card, matching the rounded surfaces used across the app.
class _OtpError extends StatelessWidget {
  const _OtpError({required this.message, required this.onClear});

  final String message;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.only(left: r.rw(14)),
        decoration: BoxDecoration(
          color: AppColors.errorBg,
          borderRadius: BorderRadius.circular(r.radiusMd),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: r.iconSm + 2,
              color: AppColors.error,
            ),
            SizedBox(width: r.rw(10)),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: r.rh(8)),
                child: Text(
                  message,
                  style: r.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onClear,
              icon: Icon(
                Icons.close_rounded,
                size: r.iconSm,
                color: AppColors.textMuted,
              ),
              tooltip: 'Clear code',
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeBoxes extends StatelessWidget {
  const _CodeBoxes({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const length = AppConstants.otpLength;
    final code = controller.text;
    final active = code.length.clamp(0, length - 1);

    return Stack(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < length; i++) ...[
              if (i > 0) SizedBox(width: r.rw(10)),
              _box(context, i, code, focusNode.hasFocus && i == active),
            ],
          ],
        ),
        Positioned.fill(
          child: AutofillGroup(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              expands: true,
              maxLines: null,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(length),
              ],
              showCursor: false,
              style: const TextStyle(color: Colors.transparent),
              decoration: const InputDecoration(
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
              ),
              onChanged: onChanged,
              // Editing always happens at the end of the code.
              onTap: () => controller.selection = TextSelection.collapsed(
                offset: controller.text.length,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _box(BuildContext context, int index, String code, bool active) {
    final r = context.r;
    final color = hasError
        ? AppColors.error
        : active
        ? AppColors.brandOrange
        : AppColors.inputBorder;

    return Container(
      key: Key('otp-box-$index'),
      width: r.rw(48),
      padding: EdgeInsets.symmetric(vertical: r.rh(10)),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r.radiusSm),
        border: Border.all(
          color: color,
          width: active
              ? 2
              : hasError
              ? 1.5
              : 1,
        ),
      ),
      child: Text(
        index < code.length ? code[index] : '',
        style: TextStyle(
          fontSize: r.sp(20),
          fontWeight: FontWeight.w700,
          color: hasError ? AppColors.error : AppColors.textPrimary,
        ),
      ),
    );
  }
}
