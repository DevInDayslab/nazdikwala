import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/vendor_shell_screen.dart';

class LaunchConfirmationScreen extends StatelessWidget {
  const LaunchConfirmationScreen({
    super.key,
    required this.shopName,
    this.visibilityRadiusMeters =
        AppConstants.customerVisibilityRadiusMeters,
  });

  final String shopName;
  final int visibilityRadiusMeters;

  void _goToDashboard(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => VendorShellScreen(shopName: shopName),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final displayName = shopName.trim().isEmpty ? 'Your shop' : shopName.trim();

    return PopScope(
      canPop: false,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Scaffold(
          backgroundColor: AppColors.vendorDark,
          body: SafeArea(
            child: Padding(
              padding: r.screenPadding,
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: r.rw(88),
                          height: r.rw(88),
                          decoration: const BoxDecoration(
                            color: AppColors.brandOrange,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: r.sp(48),
                            color: Colors.white,
                          ),
                        ),
                        VGapPx(28),
                        Text(
                          "You're live on nazdikwala!",
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(26),
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            height: 1.25,
                            letterSpacing: -0.4,
                          ),
                        ),
                        VGapPx(14),
                        Text(
                          '$displayName is now visible to customers '
                          'within $visibilityRadiusMeters meters.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w400,
                            color: Colors.white.withValues(alpha: 0.88),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: r.rh(54),
                    child: ElevatedButton(
                      key: const Key('go_to_dashboard'),
                      onPressed: () => _goToDashboard(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.vendorDark,
                        elevation: 0,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.rw(28)),
                        ),
                        textStyle: GoogleFonts.inter(
                          fontSize: r.sp(16),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Go to Dashboard'),
                    ),
                  ),
                  VGapPx(24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
