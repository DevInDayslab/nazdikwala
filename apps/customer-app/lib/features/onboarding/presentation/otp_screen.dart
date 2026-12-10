import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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

  late final List<TextEditingController> _controllers = List.generate(
    _otpLength,
    (_) => TextEditingController(),
  );
  late final List<FocusNode> _focusNodes = List.generate(
    _otpLength,
    (_) => FocusNode(),
  );
  int _secondsRemaining = 30;
  Timer? _timer;
  String? _errorMessage;
  bool _isVerifying = false;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _startTimer();
    for (var i = 0; i < _otpLength; i++) {
      final index = i;
      _focusNodes[index].onKeyEvent = (node, event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.backspace) {
          return KeyEventResult.ignored;
        }

        if (_controllers[index].text.isEmpty && index > 0) {
          _controllers[index - 1].clear();
          _focusNodes[index - 1].requestFocus();
          setState(() => _errorMessage = null);
          return KeyEventResult.handled;
        }

        return KeyEventResult.ignored;
      };
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes.first.requestFocus();
    });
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
    for (final controller in _controllers) {
      controller.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _clearOtp() {
    for (final controller in _controllers) {
      controller.clear();
    }
    setState(() => _errorMessage = null);
    _focusNodes.first.requestFocus();
  }

  void _onDigitChanged(int index, String value) {
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      if (digits.isEmpty) {
        _controllers[index].clear();
        return;
      }
      if (digits.length < _otpLength) {
        // Typing over a filled box: keep only the newly typed digit.
        _controllers[index].text = digits[digits.length - 1];
        if (index < _otpLength - 1) _focusNodes[index + 1].requestFocus();
      } else {
        // Autofill / paste of the full code: spread across every box.
        for (var i = 0; i < _otpLength; i++) {
          _controllers[i].text = digits[i];
        }
        _focusNodes[_otpLength - 1].requestFocus();
      }
      setState(() => _errorMessage = null);
      if (_otp.length == _otpLength) _verifyOtp();
      return;
    }

    if (value.isEmpty) {
      setState(() => _errorMessage = null);
      return;
    }

    if (index < _otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() => _errorMessage = null);

    if (_otp.length == _otpLength) {
      _verifyOtp();
    }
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
    final boxGap = r.rw(10);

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
                      AutofillGroup(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_otpLength, (index) {
                            final hasError = _errorMessage != null;

                            return SizedBox(
                              width:
                                  r.rw(48) +
                                  (index < _otpLength - 1 ? boxGap : 0),
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: index < _otpLength - 1 ? boxGap : 0,
                                ),
                                child: TextField(
                                  controller: _controllers[index],
                                  focusNode: _focusNodes[index],
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  autofillHints: const [
                                    AutofillHints.oneTimeCode,
                                  ],
                                  style: TextStyle(
                                    fontSize: r.sp(20),
                                    fontWeight: FontWeight.w700,
                                    color: hasError
                                        ? AppColors.error
                                        : AppColors.textPrimary,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(
                                      _otpLength,
                                    ),
                                  ],
                                  decoration: InputDecoration(
                                    counterText: '',
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: r.rh(10),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        r.radiusSm,
                                      ),
                                      borderSide: BorderSide(
                                        color: hasError
                                            ? AppColors.error
                                            : AppColors.inputBorder,
                                        width: hasError ? 1.5 : 1,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        r.radiusSm,
                                      ),
                                      borderSide: BorderSide(
                                        color: hasError
                                            ? AppColors.error
                                            : AppColors.brandOrange,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  onChanged: (value) =>
                                      _onDigitChanged(index, value),
                                  onTap: () => _controllers[index].selection =
                                      TextSelection.collapsed(
                                        offset: _controllers[index].text.length,
                                      ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      if (_errorMessage != null) ...[
                        VGapPx(12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: r.labelMedium.copyWith(
                                  color: AppColors.error,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: _clearOtp,
                              icon: Icon(
                                Icons.close_rounded,
                                size: r.iconSm,
                                color: AppColors.error,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              tooltip: 'Clear OTP',
                            ),
                          ],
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
