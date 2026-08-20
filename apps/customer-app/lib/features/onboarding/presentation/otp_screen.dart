import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/application/auth_provider.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/onboarding_provider.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controllers = List.generate(4, (_) => TextEditingController());
  final _focusNodes = List.generate(4, (_) => FocusNode());
  int _secondsRemaining = 30;
  Timer? _timer;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _startTimer();
    for (var i = 0; i < 4; i++) {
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
      for (var i = 0; i < digits.length && index + i < 4; i++) {
        _controllers[index + i].text = digits[i];
      }
      final nextIndex = (index + digits.length).clamp(0, 3);
      _focusNodes[nextIndex].requestFocus();
      setState(() => _errorMessage = null);
      if (_otp.length == 4) {
        _verifyOtp();
      }
      return;
    }

    if (value.isEmpty) {
      setState(() => _errorMessage = null);
      return;
    }

    if (index < 3) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() => _errorMessage = null);

    if (_otp.length == 4) {
      _verifyOtp();
    }
  }

  Future<void> _verifyOtp() async {
    final phone = ref.read(onboardingProvider).phoneNumber;
    final fullPhone = '${AppConstants.countryCode}$phone';

    if (AppConfig.useApi) {
      try {
        await verifyLoginOtp(
          ref,
          phone: fullPhone,
          otp: _otp,
        );
        ref.read(onboardingProvider.notifier).markAuthenticated();
        if (!mounted) return;
        context.go(AppRoutes.name);
        return;
      } on Exception catch (error) {
        if (!mounted) return;
        setState(() {
          _errorMessage = error.toString().replaceFirst('Exception: ', '');
        });
        return;
      }
    }

    if (_otp == AppConstants.defaultOtp) {
      ref.read(onboardingProvider.notifier).markAuthenticated();
      context.go(AppRoutes.name);
      return;
    }

    setState(() {
      _errorMessage = 'Invalid OTP. Use ${AppConstants.defaultOtp} for now.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final phone = ref.watch(onboardingProvider).phoneNumber;
    final formattedPhone =
        '${AppConstants.countryCode} ${phone.substring(0, 5)} ${phone.substring(5)}';
    final boxWidth = r.w(0.164);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: r.screenPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: Icon(Icons.arrow_back_ios_new_rounded, size: r.iconMd),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              VGapPx(24),
              Text('Verify your number', style: r.titleLarge),
              VGapPx(8),
              Text.rich(
                TextSpan(
                  style: r.bodyLarge,
                  children: [
                    const TextSpan(text: "We've sent a 4-digit code to "),
                    TextSpan(
                      text: formattedPhone,
                      style: r.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              VGapPx(32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(4, (index) {
                  final hasError = _errorMessage != null;

                  return SizedBox(
                    width: boxWidth,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      maxLength: 1,
                      style: TextStyle(
                        fontSize: r.sp(24),
                        fontWeight: FontWeight.w700,
                        color: hasError
                            ? AppColors.error
                            : AppColors.textPrimary,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        counterText: '',
                        contentPadding: EdgeInsets.symmetric(
                          vertical: r.rh(16),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(r.radiusSm),
                          borderSide: BorderSide(
                            color: hasError
                                ? AppColors.error
                                : AppColors.inputBorder,
                            width: hasError ? 1.5 : 1,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(r.radiusSm),
                          borderSide: BorderSide(
                            color: hasError
                                ? AppColors.error
                                : AppColors.welcomeButton,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (value) => _onDigitChanged(index, value),
                      onTap: () => _controllers[index].selection =
                          TextSelection.collapsed(
                        offset: _controllers[index].text.length,
                      ),
                    ),
                  );
                }),
              ),
              if (_errorMessage != null) ...[
                VGapPx(12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: r.labelMedium.copyWith(color: AppColors.error),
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
                        onPressed: _startTimer,
                        child: const Text('Resend code'),
                      ),
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Verify & Continue',
                onPressed: _otp.length == 4 ? _verifyOtp : null,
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
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
}
