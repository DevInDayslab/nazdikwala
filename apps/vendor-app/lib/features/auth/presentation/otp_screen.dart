import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/auth/account_disabled.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../vendor/application/vendor_home.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../../vendor/domain/vendor_profile.dart';
import '../application/auth_provider.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, required this.phone, required this.reqId});

  final String phone;
  final String reqId;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _controllers = List.generate(
    AppConstants.otpLength,
    (_) => TextEditingController(),
  );
  final _focusNodes = List.generate(AppConstants.otpLength, (_) => FocusNode());
  int _secondsRemaining = 30;
  Timer? _timer;
  String? _errorMessage;
  bool _verifying = false;
  late String _reqId;

  @override
  void initState() {
    super.initState();
    _reqId = widget.reqId;
    _startTimer();
    for (var i = 0; i < AppConstants.otpLength; i++) {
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
    for (final c in _controllers) {
      c.dispose();
    }
    for (final n in _focusNodes) {
      n.dispose();
    }
    super.dispose();
  }

  String get _otp => _controllers.map((c) => c.text).join();

  void _clearOtp() {
    for (final c in _controllers) {
      c.clear();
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
      if (digits.length < AppConstants.otpLength) {
        // Typing over a filled box: keep only the newly typed digit.
        _controllers[index].text = digits[digits.length - 1];
        if (index < AppConstants.otpLength - 1)
          _focusNodes[index + 1].requestFocus();
      } else {
        // Autofill / paste of the full code: spread across every box.
        for (var i = 0; i < AppConstants.otpLength; i++) {
          _controllers[i].text = digits[i];
        }
        _focusNodes[AppConstants.otpLength - 1].requestFocus();
      }
      setState(() => _errorMessage = null);
      if (_otp.length == AppConstants.otpLength) _verifyOtp();
      return;
    }

    if (value.isEmpty) {
      setState(() => _errorMessage = null);
      return;
    }

    if (index < AppConstants.otpLength - 1) {
      _focusNodes[index + 1].requestFocus();
    }

    setState(() => _errorMessage = null);

    if (_otp.length == AppConstants.otpLength) _verifyOtp();
  }

  Future<void> _verifyOtp() async {
    if (_verifying) return;
    setState(() {
      _verifying = true;
      _errorMessage = null;
    });

    var navigated = false;
    try {
      final session = await verifyVendorLoginOtpAndCreateSession(
        ref,
        phone: widget.phone,
        reqId: _reqId,
        otp: _otp,
      );
      if (!mounted) return;
      if (session == null) {
        setState(() {
          _errorMessage = 'Invalid OTP. Please try again.';
        });
        return;
      }

      ref.invalidate(authSessionProvider);
      ref.invalidate(myVendorProvider);
      if (!mounted) return;
      await _goToPostAuthHome();
      navigated = true;
    } on Object catch (error) {
      if (!mounted) return;
      if (isAccountDisabledError(error)) {
        final message = error is ApiException ? error.message : null;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => AccountDisabledScreen(message: message),
          ),
          (_) => false,
        );
        return;
      }
      setState(() {
        _errorMessage = error is ApiException
            ? error.message
            : 'Invalid OTP. Please try again.';
      });
    } finally {
      if (mounted && !navigated) setState(() => _verifying = false);
    }
  }

  Future<void> _goToPostAuthHome() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final cached = ref.read(vendorProfileLocalStoreProvider).loadProfile();
    if (cached != null) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => vendorHomeOrSetup(cached)),
        (_) => false,
      );
      unawaited(() async {
        try {
          await ref.read(myVendorProvider.future);
        } catch (_) {}
      }());
      return;
    }

    VendorProfile? vendor;
    try {
      vendor = await ref.read(myVendorProvider.future);
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => vendorHomeOrSetup(vendor)),
      (_) => false,
    );
  }

  Future<void> _resendOtp() async {
    try {
      final reqId = await resendVendorLoginOtp(ref, _reqId);
      _reqId = reqId;
      _startTimer();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : error.toString(),
          ),
        ),
      );
    }
  }

  String get _formattedPhone {
    final p = widget.phone;
    if (p.length == 10) {
      return '${AppConstants.countryCode} ${p.substring(0, 5)} ${p.substring(5)}';
    }
    return '${AppConstants.countryCode} $p';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Padding(
            padding: r.screenPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                VGapPx(12),
                _BackButton(r: r),
                VGapPx(28),
                Text(
                  'Verify your number',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(26),
                    fontWeight: FontWeight.w800,
                    color: AppColors.vendorDark,
                    height: 1.2,
                    letterSpacing: -0.4,
                  ),
                ),
                VGapPx(10),
                Text.rich(
                  TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14.5),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                    children: [
                      TextSpan(
                        text:
                            "We've sent a ${AppConstants.otpLength}-digit code to ",
                      ),
                      TextSpan(
                        text: _formattedPhone,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(14.5),
                          fontWeight: FontWeight.w600,
                          color: AppColors.vendorDark,
                        ),
                      ),
                    ],
                  ),
                ),
                VGapPx(36),
                AutofillGroup(
                  child: _OtpBoxRow(
                    r: r,
                    controllers: _controllers,
                    focusNodes: _focusNodes,
                    hasError: _errorMessage != null,
                    onChanged: _onDigitChanged,
                  ),
                ),
                if (_errorMessage != null) ...[
                  VGapPx(12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w500,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: _clearOtp,
                        child: Icon(
                          Icons.close_rounded,
                          size: r.sp(18),
                          color: AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ],
                VGapPx(20),
                _TimerHint(
                  r: r,
                  seconds: _secondsRemaining,
                  onResend: _resendOtp,
                ),
                const Spacer(),
                _VerifyButton(
                  r: r,
                  enabled: _otp.length == AppConstants.otpLength && !_verifying,
                  loading: _verifying,
                  onPressed: _verifyOtp,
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

class _BackButton extends StatelessWidget {
  const _BackButton({required this.r});

  final AppResponsive r;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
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
    );
  }
}

class _OtpBoxRow extends StatelessWidget {
  const _OtpBoxRow({
    required this.r,
    required this.controllers,
    required this.focusNodes,
    required this.hasError,
    required this.onChanged,
  });

  final AppResponsive r;
  final List<TextEditingController> controllers;
  final List<FocusNode> focusNodes;
  final bool hasError;
  final void Function(int index, String value) onChanged;

  @override
  Widget build(BuildContext context) {
    final boxSize = r.w(0.118);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(AppConstants.otpLength, (index) {
        return _OtpBox(
          r: r,
          size: boxSize,
          controller: controllers[index],
          focusNode: focusNodes[index],
          hasError: hasError,
          onChanged: (v) => onChanged(index, v),
          onTap: () => controllers[index].selection = TextSelection.collapsed(
            offset: controllers[index].text.length,
          ),
        );
      }),
    );
  }
}

class _OtpBox extends StatefulWidget {
  const _OtpBox({
    required this.r,
    required this.size,
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
    required this.onTap,
  });

  final AppResponsive r;
  final double size;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onTap;

  @override
  State<_OtpBox> createState() => _OtpBoxState();
}

class _OtpBoxState extends State<_OtpBox> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocusChange);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocusChange);
    super.dispose();
  }

  void _onFocusChange() {
    setState(() => _focused = widget.focusNode.hasFocus);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.r;
    final isFilled = widget.controller.text.isNotEmpty;

    Color borderColor;
    Color bgColor;
    double borderWidth;

    if (widget.hasError) {
      borderColor = AppColors.error;
      bgColor = AppColors.errorBg;
      borderWidth = 1.5;
    } else if (_focused) {
      borderColor = AppColors.brandOrange;
      bgColor = AppColors.surface;
      borderWidth = 2;
    } else if (isFilled) {
      borderColor = AppColors.vendorDark;
      bgColor = AppColors.surface;
      borderWidth = 1.5;
    } else {
      borderColor = Colors.transparent;
      bgColor = AppColors.background;
      borderWidth = 0;
    }

    final digitSize = r.sp(22);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: widget.size,
      height: widget.size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        cursorColor: AppColors.brandOrange,
        cursorWidth: 2,
        cursorHeight: digitSize,
        style: GoogleFonts.inter(
          fontSize: digitSize,
          fontWeight: FontWeight.w700,
          height: 1,
          color: widget.hasError ? AppColors.error : AppColors.vendorDark,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(AppConstants.otpLength),
        ],
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          isCollapsed: true,
          contentPadding: EdgeInsets.zero,
        ),
        onChanged: widget.onChanged,
        onTap: widget.onTap,
      ),
    );
  }
}

class _TimerHint extends StatelessWidget {
  const _TimerHint({
    required this.r,
    required this.seconds,
    required this.onResend,
  });

  final AppResponsive r;
  final int seconds;
  final VoidCallback onResend;

  @override
  Widget build(BuildContext context) {
    final timerStr =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

    if (seconds > 0) {
      return Text.rich(
        TextSpan(
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
            height: 1.5,
          ),
          children: [
            TextSpan(
              text:
                  'Auto-verifies on the ${AppConstants.otpLength}th digit · Resend in ',
            ),
            TextSpan(
              text: timerStr,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        Text(
          "Didn't receive the code? ",
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            color: AppColors.textMuted,
          ),
        ),
        GestureDetector(
          onTap: onResend,
          child: Text(
            'Resend',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w700,
              color: AppColors.brandOrange,
            ),
          ),
        ),
      ],
    );
  }
}

class _VerifyButton extends StatelessWidget {
  const _VerifyButton({
    required this.r,
    required this.enabled,
    required this.onPressed,
    this.loading = false,
  });

  final AppResponsive r;
  final bool enabled;
  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: r.rh(54),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.vendorDark,
          disabledBackgroundColor: AppColors.vendorDark.withValues(alpha: 0.45),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white.withValues(alpha: 0.6),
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
        child: loading
            ? SizedBox(
                width: r.sp(22),
                height: r.sp(22),
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text('Verify & Continue'),
      ),
    );
  }
}
