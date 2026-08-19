import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/data/orders_mock_data.dart';
import '../application/profile_provider.dart';
import 'widgets/profile_widgets.dart';

abstract final class ProfileConstants {
  static const defaultAvatarUrl =
      'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200&q=80';
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static String formatPhone(String phone) {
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

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text(
          'You will need to sign in again to access your account.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              ref.read(onboardingProvider.notifier).reset();
              Navigator.of(dialogContext).pop();
              context.go(AppRoutes.welcome);
            },
            child: const Text(
              'Log out',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarding = ref.watch(onboardingProvider);
    final profile = ref.watch(profileProvider);
    final name = onboarding.fullName.isNotEmpty
        ? onboarding.fullName
        : 'Rahul Sharma';
    final phone = formatPhone(onboarding.phoneNumber);
    final ordersCount =
        OrdersMockData.activeOrders.length + OrdersMockData.pastOrders.length;

    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(bottom: r.rh(24)),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.screenPadding.left,
                r.rh(8),
                r.screenPadding.right,
                0,
              ),
              child: Text(
                'Profile',
                style: GoogleFonts.inter(
                  fontSize: r.sp(22),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.15,
                ),
              ),
            ),
            VGapPx(16),
            ProfileHeroCard(
              name: name,
              phone: phone,
              email: profile.email,
              avatarUrl: ProfileConstants.defaultAvatarUrl,
              isPremium: profile.isPremium,
              onEdit: () => context.push(AppRoutes.profileEdit),
            ),
            VGapPx(14),
            ProfileQuickStats(
              ordersCount: ordersCount,
              wishlistCount: profile.wishlist.length,
              onOrdersTap: () => context.push(AppRoutes.orders),
              onWishlistTap: () => context.push(AppRoutes.profileWishlist),
            ),
            VGapPx(14),
            ProfilePremiumBanner(
              isPremium: profile.isPremium,
              onUpgrade: () => context.push(AppRoutes.profilePremium),
            ),
            if (!profile.isPremium) VGapPx(14),
            const ProfileSectionTitle(title: 'Account'),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'My Orders',
                  subtitle: '$ordersCount orders',
                  icon: LucideIcons.package,
                  onTap: () => context.push(AppRoutes.orders),
                ),
                ProfileMenuItem(
                  label: 'Saved Addresses',
                  subtitle: '${profile.addresses.length} saved',
                  icon: LucideIcons.mapPin,
                  onTap: () => context.push(AppRoutes.profileAddresses),
                ),
                ProfileMenuItem(
                  label: 'Wishlist',
                  subtitle: '${profile.wishlist.length} items',
                  icon: LucideIcons.heart,
                  onTap: () => context.push(AppRoutes.profileWishlist),
                ),
              ],
            ),
            const ProfileSectionTitle(title: 'Notifications'),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Order updates',
                  subtitle: 'Delivery and status alerts',
                  icon: LucideIcons.bell,
                  showChevron: false,
                  trailing: Switch.adaptive(
                    value: profile.preferences.orderUpdates,
                    activeThumbColor: AppColors.homeNavActive,
                    onChanged: ref
                        .read(profileProvider.notifier)
                        .toggleOrderUpdates,
                  ),
                ),
                ProfileMenuItem(
                  label: 'Offers & deals',
                  subtitle: 'Discounts from nearby sellers',
                  icon: LucideIcons.tag,
                  showChevron: false,
                  trailing: Switch.adaptive(
                    value: profile.preferences.offersAndDeals,
                    activeThumbColor: AppColors.homeNavActive,
                    onChanged: ref
                        .read(profileProvider.notifier)
                        .toggleOffersAndDeals,
                  ),
                ),
                ProfileMenuItem(
                  label: 'SMS alerts',
                  subtitle: 'Important account messages',
                  icon: LucideIcons.messageSquare,
                  showChevron: false,
                  trailing: Switch.adaptive(
                    value: profile.preferences.smsAlerts,
                    activeThumbColor: AppColors.homeNavActive,
                    onChanged: ref
                        .read(profileProvider.notifier)
                        .toggleSmsAlerts,
                  ),
                ),
              ],
            ),
            const ProfileSectionTitle(title: 'Support'),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Help Center',
                  subtitle: 'FAQs and support',
                  icon: LucideIcons.circleHelp,
                  onTap: () => context.push(AppRoutes.profileHelp),
                ),
                ProfileMenuItem(
                  label: 'Terms & Conditions',
                  icon: LucideIcons.shieldCheck,
                  onTap: () => context.push(AppRoutes.profileTerms),
                ),
              ],
            ),
            VGapPx(12),
            ProfileMenuGroup(
              items: [
                ProfileMenuItem(
                  label: 'Log Out',
                  icon: LucideIcons.logOut,
                  isDestructive: true,
                  showChevron: false,
                  onTap: () => _confirmLogout(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
