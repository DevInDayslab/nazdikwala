import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/vendor_notification_preferences_provider.dart';

/// Store tab: notification and in-app alert preferences for vendors.
class VendorPreferencesScreen extends ConsumerWidget {
  const VendorPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final prefs = ref.watch(vendorNotificationPreferencesProvider);
    final notifier = ref.read(vendorNotificationPreferencesProvider.notifier);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(8),
                  r.rh(4),
                  r.rw(12),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('vendor_preferences_back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Preferences',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(20),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(16),
                    r.rh(8),
                    r.rw(16),
                    r.rh(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ORDERS',
                        style: GoogleFonts.inter(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                          color: AppColors.textMuted,
                        ),
                      ),
                      VGapPx(10),
                      _ToggleCard(
                        key: const Key('pref_new_order_push'),
                        title: 'New order notifications',
                        subtitle:
                            'Show push alerts when a customer places an order',
                        value: prefs.newOrderPushNotifications,
                        onChanged: notifier.setNewOrderPushNotifications,
                      ),
                      VGapPx(10),
                      _ToggleCard(
                        key: const Key('pref_new_order_popup'),
                        title: 'New order in-app pop-ups',
                        subtitle:
                            'Show a pop-up on catalogue, dashboard, and messages when a new order arrives',
                        value: prefs.newOrderInAppPopups,
                        onChanged: notifier.setNewOrderInAppPopups,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToggleCard extends StatelessWidget {
  const _ToggleCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(16), vertical: r.rh(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                VGapPx(4),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.brandOrange,
          ),
        ],
      ),
    );
  }
}
