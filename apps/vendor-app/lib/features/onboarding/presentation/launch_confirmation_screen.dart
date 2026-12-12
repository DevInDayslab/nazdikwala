import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/logout_dialog.dart';
import '../../../core/widgets/support_sheet.dart';
import '../../auth/application/vendor_logout.dart';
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

  Future<void> _logout() async {
    if (!await showLogoutDialog(context) || !mounted) return;
    await signOutVendor(context, ref);
  }

  bool get _isPending => _status != 'REJECTED' && _status != 'SUSPENDED';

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
    final displayName = widget.shopName.trim().isEmpty
        ? 'Your shop'
        : widget.shopName.trim();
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
                  VGapPx(8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _HeaderAction(
                        key: const Key('review_logout'),
                        icon: Icons.logout_rounded,
                        label: 'Log out',
                        onPressed: _logout,
                      ),
                      _HeaderAction(
                        key: const Key('review_help'),
                        icon: Icons.help_outline_rounded,
                        label: 'Help',
                        onPressed: () => showSupportSheet(context),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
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
                            if (_isPending) ...[
                              VGapPx(28),
                              const _ReviewTimeline(),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  VGapPx(12),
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

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: Colors.white.withValues(alpha: 0.10),
        minimumSize: const Size(48, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: const StadiumBorder(),
        textStyle: GoogleFonts.inter(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ReviewTimeline extends StatelessWidget {
  const _ReviewTimeline();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        children: [
          _TimelineStep(
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
            title: 'Application received',
            detail: 'Your shop details are with our team.',
          ),
          _TimelineStep(
            icon: Icons.schedule_rounded,
            color: AppColors.brandOrange,
            title: 'Review in progress',
            detail: 'Usually takes up to 7 working days.',
          ),
          _TimelineStep(
            icon: Icons.storefront_rounded,
            color: AppColors.vendorDarkTextMuted,
            title: 'Go live',
            detail: 'Customers nearby can find your shop.',
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
