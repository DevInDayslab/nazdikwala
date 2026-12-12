import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/legal/legal_document_screen.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/app_logo.dart';
import '../../../core/widgets/support_sheet.dart';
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
  late final TapGestureRecognizer _termsTap = TapGestureRecognizer()
    ..onTap = () => LegalDocumentScreen.open(context, LegalDocument.terms);
  late final TapGestureRecognizer _privacyTap = TapGestureRecognizer()
    ..onTap = () => LegalDocumentScreen.open(context, LegalDocument.privacy);
  String? _phoneError;

  @override
  void dispose() {
    _phoneController.dispose();
    _phoneFocusNode.dispose();
    _termsTap.dispose();
    _privacyTap.dispose();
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
          : error
                .toString()
                .replaceFirst('StateError: ', '')
                .replaceFirst('Exception: ', '');
      setState(() => _phoneError = message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    // The header gives up its room so the button stays above the keyboard.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final linkStyle = GoogleFonts.inter(
      fontSize: r.sp(13),
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
      decoration: TextDecoration.underline,
    );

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
              child: AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: _LoginHeader(compact: typing),
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          24,
                          20,
                          typing ? 16 : bottomInset + 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Log in or register your shop',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(19),
                                fontWeight: FontWeight.w800,
                                color: AppColors.vendorDark,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'We will text a one-time code to your mobile.',
                              style: GoogleFonts.inter(
                                fontSize: r.sp(13),
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 18),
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
                            VGapPx(16),
                            _SendOtpButton(
                              r: r,
                              loading: _sending,
                              onPressed: _sendOtp,
                            ),
                            if (!typing) ...[
                              const SizedBox(height: 4),
                              Center(
                                child: TextButton.icon(
                                  onPressed: () => showSupportSheet(context),
                                  icon: const Icon(
                                    Icons.help_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Need help signing in?'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.textSecondary,
                                    minimumSize: const Size(48, 48),
                                  ),
                                ),
                              ),
                            ],
                            const Spacer(),
                            const SizedBox(height: 16),
                            // App Store 1.2: the terms are stated, with links,
                            // before an account can be created.
                            SizedBox(
                              width: double.infinity,
                              child: Text.rich(
                                TextSpan(
                                  style: GoogleFonts.inter(
                                    fontSize: r.sp(13),
                                    color: AppColors.textSecondary,
                                    height: 1.8,
                                  ),
                                  children: [
                                    const TextSpan(
                                      text:
                                          'By continuing, you agree to the '
                                          'Gloxal\n',
                                    ),
                                    TextSpan(
                                      text: 'Partner Terms',
                                      recognizer: _termsTap,
                                      style: linkStyle,
                                    ),
                                    const TextSpan(text: ' and '),
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      recognizer: _privacyTap,
                                      style: linkStyle,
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
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginHeader extends StatelessWidget {
  const _LoginHeader({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, compact ? 16 : 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppLogo(size: r.sp(36)),
              const SizedBox(width: 10),
              Text(
                'Gloxal',
                style: GoogleFonts.inter(
                  fontSize: r.sp(19),
                  fontWeight: FontWeight.w800,
                  color: AppColors.vendorDarkText,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.brandOrange.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'PARTNER',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(10),
                    fontWeight: FontWeight.w800,
                    color: AppColors.brandOrange,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
          if (!compact) ...[
            const SizedBox(height: 28),
            Text(
              'Grow your local\nbusiness today.',
              style: GoogleFonts.inter(
                fontSize: r.sp(30),
                fontWeight: FontWeight.w800,
                color: AppColors.vendorDarkText,
                height: 1.18,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 20),
            const _Benefit(
              icon: Icons.storefront_rounded,
              text: 'Get discovered by customers nearby',
            ),
            const _Benefit(
              icon: Icons.account_balance_wallet_outlined,
              text: 'Payments come straight to your UPI',
            ),
            const _Benefit(
              icon: Icons.percent_rounded,
              text: 'Zero commission on orders',
            ),
          ],
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: AppColors.brandOrange),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.inter(
                fontSize: context.r.sp(13.5),
                fontWeight: FontWeight.w500,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ),
        ],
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
          Container(width: 1, height: r.rh(28), color: AppColors.border),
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
