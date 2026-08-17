import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'widgets/profile_widgets.dart';

abstract final class ProfileConstants {
  static const defaultAvatarUrl =
      'https://images.unsplash.com/photo-1501785888041-af3ef285b470?w=200&q=80';
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static String _formatPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      final local = digits.substring(2);
      return '+91 ${local.substring(0, 5)} ${local.substring(5)}';
    }
    return phone.isNotEmpty ? phone : '+91 98765 43210';
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature coming soon')),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(onboardingProvider);
    final name =
        state.fullName.isNotEmpty ? state.fullName : 'Rahul Sharma';
    final phone = _formatPhone(state.phoneNumber);

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(bottom: context.r.rh(24)),
          children: [
            const ProfileHeader(),
            VGapPx(16),
            ProfileUserCard(
              name: name,
              phone: phone,
              avatarUrl: ProfileConstants.defaultAvatarUrl,
              onEdit: () => _showComingSoon(context, 'Edit profile'),
            ),
            VGapPx(14),
            ProfilePremiumBanner(
              onUpgrade: () => _showComingSoon(context, 'Premium upgrade'),
            ),
            VGapPx(14),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Messages',
                  icon: LucideIcons.messageCircle,
                  onTap: () => openMessages(context),
                ),
                ProfileMenuItem(
                  label: 'Saved Addresses',
                  icon: LucideIcons.mapPin,
                  onTap: () => _showComingSoon(context, 'Saved addresses'),
                ),
              ],
            ),
            VGapPx(12),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Wishlist',
                  icon: LucideIcons.heart,
                  onTap: () => _showComingSoon(context, 'Wishlist'),
                ),
                ProfileMenuItem(
                  label: 'Ad Wallet',
                  icon: LucideIcons.wallet,
                  onTap: () => _showComingSoon(context, 'Ad wallet'),
                ),
              ],
            ),
            VGapPx(12),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Help Center',
                  icon: LucideIcons.circleHelp,
                  onTap: () => _showComingSoon(context, 'Help center'),
                ),
                ProfileMenuItem(
                  label: 'Terms & Conditions',
                  icon: LucideIcons.shieldCheck,
                  onTap: () => _showComingSoon(context, 'Terms & conditions'),
                ),
              ],
            ),
            VGapPx(12),
            ProfileLogoutTile(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Logged out')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
