import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/presentation/shop_setup_screen.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone});

  final String phone;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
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
    // Handle paste: multi-char input
    if (value.length > 1) {
      final digits = value.replaceAll(RegExp(r'\D'), '');
      for (var i = 0; i < digits.length && index + i < 4; i++) {
        _controllers[index + i].text = digits[i];
      }
      final nextIndex = (index + digits.length).clamp(0, 3);
      _focusNodes[nextIndex].requestFocus();
      setState(() => _errorMessage = null);
      if (_otp.length == 4) _verifyOtp();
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

    if (_otp.length == 4) _verifyOtp();
  }

  void _verifyOtp() {
    if (_otp == AppConstants.defaultOtp) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => const ShopSetupScreen(),
        ),
        (route) => false,
      );
      return;
    }
    setState(() {
      _errorMessage = 'Invalid OTP. Use ${AppConstants.defaultOtp} for now.';
    });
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
                      const TextSpan(text: "We've sent a 4-digit code to "),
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
                _OtpBoxRow(
                  r: r,
                  controllers: _controllers,
                  focusNodes: _focusNodes,
                  hasError: _errorMessage != null,
                  onChanged: _onDigitChanged,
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
                _TimerHint(r: r, seconds: _secondsRemaining, onResend: _startTimer),
                const Spacer(),
                _VerifyButton(
                  r: r,
                  enabled: _otp.length == 4,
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
    final boxSize = r.w(0.178);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(4, (index) {
        return _OtpBox(
          r: r,
          size: boxSize,
          controller: controllers[index],
          focusNode: focusNodes[index],
          hasError: hasError,
          onChanged: (v) => onChanged(index, v),
          onTap: () => controllers[index].selection =
              TextSelection.collapsed(offset: controllers[index].text.length),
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
      // empty + unfocused
      borderColor = Colors.transparent;
      bgColor = AppColors.background;
      borderWidth = 0;
    }

    final digitSize = r.sp(26);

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
        maxLength: 1,
        cursorColor: AppColors.brandOrange,
        cursorWidth: 2,
        cursorHeight: digitSize,
        style: GoogleFonts.inter(
          fontSize: digitSize,
          fontWeight: FontWeight.w700,
          height: 1,
          color: widget.hasError ? AppColors.error : AppColors.vendorDark,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
            const TextSpan(text: 'Auto-verifies on the 4th digit · Resend in '),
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
  });

  final AppResponsive r;
  final bool enabled;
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
        child: const Text('Verify & Continue'),
      ),
    );
  }
}
