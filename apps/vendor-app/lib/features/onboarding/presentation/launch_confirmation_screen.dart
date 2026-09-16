import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/vendor_shell_screen.dart';
import '../../vendor/application/vendor_profile_provider.dart';

class LaunchConfirmationScreen extends ConsumerStatefulWidget {
  const LaunchConfirmationScreen({
    super.key,
    required this.shopName,
    this.verificationStatus = 'PENDING',
  });

  final String shopName;
  final String verificationStatus;

  @override
  ConsumerState<LaunchConfirmationScreen> createState() =>
      _LaunchConfirmationScreenState();
}

class _LaunchConfirmationScreenState
    extends ConsumerState<LaunchConfirmationScreen> {
  late String _status;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _status = widget.verificationStatus;
  }

  @override
  void didUpdateWidget(LaunchConfirmationScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.verificationStatus != widget.verificationStatus) {
      _status = widget.verificationStatus;
    }
  }

  Future<void> _checkStatus() async {
    if (_checking) return;
    setState(() => _checking = true);
    ref.invalidate(myVendorProvider);
    try {
      final vendor = await ref.read(myVendorProvider.future);
      if (!mounted) return;
      if (vendor != null && vendor.isVerified) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(
            builder: (_) => VendorShellScreen(shopName: vendor.name),
          ),
          (_) => false,
        );
        return;
      }
      setState(() {
        _status = vendor?.verificationStatus ?? _status;
        _checking = false;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _checking = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is ApiException ? error.message : error.toString(),
          ),
        ),
      );
    }
  }

  _PendingCopy _copyFor(String displayName) {
    switch (_status) {
      case 'REJECTED':
        return _PendingCopy(
          title: 'Application not approved',
          body:
              '$displayName was not approved. Contact support if you think this is a mistake.',
          icon: Icons.cancel_rounded,
        );
      case 'SUSPENDED':
        return _PendingCopy(
          title: 'Account suspended',
          body:
              '$displayName is currently suspended and is not visible to customers.',
          icon: Icons.block_rounded,
        );
      default:
        return _PendingCopy(
          title: 'Submitted for review',
          body:
              "$displayName is waiting for admin approval. It won't be visible to customers until then.",
          icon: Icons.hourglass_top_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final displayName =
        widget.shopName.trim().isEmpty ? 'Your shop' : widget.shopName.trim();
    final copy = _copyFor(displayName);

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
                            copy.icon,
                            size: r.sp(48),
                            color: Colors.white,
                          ),
                        ),
                        VGapPx(28),
                        Text(
                          copy.title,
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
                          copy.body,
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
                      key: const Key('check_status'),
                      onPressed: _checking ? null : _checkStatus,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.vendorDark,
                        disabledBackgroundColor: Colors.white.withValues(
                          alpha: 0.7,
                        ),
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
                      child: Text(_checking ? 'Checking…' : 'Check status'),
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

class _PendingCopy {
  const _PendingCopy({
    required this.title,
    required this.body,
    required this.icon,
  });

  final String title;
  final String body;
  final IconData icon;
}
