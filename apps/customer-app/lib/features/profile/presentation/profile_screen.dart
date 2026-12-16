import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/platform_features.dart';
import '../../../core/config/app_config.dart';
import '../../../core/legal/legal_document_screen.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/powered_by_devindays.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/utils/share_link.dart';
import '../../../core/widgets/app_confirm_sheet.dart';
import '../../auth/application/auth_provider.dart';
import '../../bookings/application/bookings_provider.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/data/orders_mock_data.dart';
import '../../events/application/saved_events_provider.dart';
import '../application/profile_provider.dart';
import 'widgets/profile_widgets.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../shell/presentation/main_tab_scope.dart';

class ProfileScreen extends ConsumerStatefulWidget {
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
    return phone.isNotEmpty ? phone : '';
  }

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).loadProfile();
    });
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showAppConfirmSheet(
      context,
      icon: Icons.logout_rounded,
      title: 'Log out?',
      message: 'You will need to sign in again to access your account.',
      confirmLabel: 'Log out',
    );
    if (!confirmed) return;
    await unregisterCustomerPushNotifications(ref);
    await ref.read(authRepositoryProvider).logout();
    ref.read(profileProvider.notifier).reset();
    ref.read(onboardingProvider.notifier).reset();
    if (!context.mounted) return;
    context.go(AppRoutes.welcome);
  }

  Future<void> _openSellOnGloxal() async {
    final opened = await launchUrl(
      Uri.parse(ShareLinks.sellOnGloxal),
      mode: LaunchMode.externalApplication,
    );
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the Gloxal website')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final onboarding = ref.watch(onboardingProvider);
    final name = profile.name.isNotEmpty ? profile.name : onboarding.fullName;
    final phone = ProfileScreen.formatPhone(
      profile.phone.isNotEmpty ? profile.phone : onboarding.phoneNumber,
    );
    final ordersLoading = AppConfig.useApi && !profile.isLoaded;
    final ordersCount = AppConfig.useApi
        ? profile.ordersCount
        : (OrdersMockData.activeOrders.length +
              OrdersMockData.pastOrders.length);
    final tableBookings = AppConfig.useApi
        ? ref.watch(customerTableBookingsProvider)
        : null;
    final serviceBookings = AppConfig.useApi
        ? ref.watch(customerServiceBookingsProvider)
        : null;
    final bookingsLoading =
        (tableBookings?.isLoading ?? false) ||
        (serviceBookings?.isLoading ?? false);
    final bookingsCount =
        (tableBookings?.value?.length ?? 0) +
        (serviceBookings?.value?.length ?? 0);
    final avatarUrl = profile.profileImageUrl;

    final r = context.r;

    return MainTabScope(
      tab: HomeNavItem.profile,
      keepChildWhenInactive: true,
      child: Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          bottom: false,
          child: ListView(
            physics: const BouncingScrollPhysics(),
            // Clear the floating tab bar.
            padding: EdgeInsets.only(
              bottom: r.rh(24) + 110 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  math.max(0, r.screenPadding.left - 12),
                  r.rh(8),
                  r.screenPadding.right,
                  0,
                ),
                child: Row(
                  children: [
                    Semantics(
                      label: 'Back',
                      button: true,
                      child: CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(44, 44),
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(AppRoutes.home),
                        child: Icon(
                          CupertinoIcons.back,
                          size: r.sp(26),
                          color: AppColors.navy,
                        ),
                      ),
                    ),
                    Text(
                      'Profile',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              VGapPx(16),
              ProfileHeroCard(
                name: name.isNotEmpty ? name : 'Your profile',
                phone: phone.isNotEmpty ? phone : 'Phone not available',
                email: profile.email,
                avatarUrl: avatarUrl,
                isPremium: isPremium,
                onEdit: () => context.push(AppRoutes.profileEdit),
                footer: isPremium || !canBuyPremium
                    ? null
                    : ProfilePremiumBanner(
                        isPremium: false,
                        onUpgrade: () => context.push(AppRoutes.profilePremium),
                      ),
              ),
              VGapPx(14),
              ProfileQuickStats(
                ordersCount: ordersCount,
                wishlistCount:
                    profile.favorites.length +
                    profile.wishlist.length +
                    ref.watch(savedEventsProvider).length,
                wishlistLabel: 'Saved',
                ordersLoading: ordersLoading,
                onOrdersTap: () => context.push(AppRoutes.orders),
                onWishlistTap: () => context.push(AppRoutes.profileWishlist),
                bookingsCount: bookingsCount,
                bookingsLoading: bookingsLoading,
                onBookingsTap: AppConfig.useApi
                    ? () => context.push(AppRoutes.profileBookings)
                    : null,
                // Wallet is hidden on iOS (App Store 3.1.1), as in the menu.
                walletValue: '₹${profile.walletBalance}',
                onWalletTap: defaultTargetPlatform != TargetPlatform.iOS
                    ? () => context.push(AppRoutes.profileWallet)
                    : null,
              ),
              VGapPx(14),
              const ProfileSectionTitle(title: 'Account'),
              ProfileMenuGroup(
                items: [
                  ProfileMenuItem(
                    label: 'My Orders',
                    subtitle: '$ordersCount orders',
                    subtitleLoading: ordersLoading,
                    icon: LucideIcons.package,
                    onTap: () => context.push(AppRoutes.orders),
                  ),
                  if (AppConfig.useApi)
                    ProfileMenuItem(
                      label: 'My Bookings',
                      subtitle: 'Dining & services',
                      icon: LucideIcons.calendarCheck,
                      onTap: () => context.push(AppRoutes.profileBookings),
                    ),
                  // Wallet top-ups also fund Premium (digital); hidden on iOS
                  // until StoreKit purchases are implemented (3.1.1).
                  if (defaultTargetPlatform != TargetPlatform.iOS)
                    ProfileMenuItem(
                      label: 'Wallet',
                      subtitle: '₹${profile.walletBalance}',
                      icon: LucideIcons.wallet,
                      onTap: () => context.push(AppRoutes.profileWallet),
                    ),
                  ProfileMenuItem(
                    label: 'Saved Addresses',
                    subtitle: '${profile.addresses.length} saved',
                    icon: LucideIcons.mapPin,
                    onTap: () => context.push(AppRoutes.profileAddresses),
                  ),
                  ProfileMenuItem(
                    label: 'Saved',
                    subtitle: 'Shops, products and events',
                    icon: LucideIcons.heart,
                    onTap: () => context.push(AppRoutes.profileWishlist),
                  ),
                  if (AppConfig.useApi) ...[
                    ProfileMenuItem(
                      label: 'My ads',
                      subtitle: 'Buy & Sell listings',
                      icon: LucideIcons.tags,
                      onTap: () => context.push(AppRoutes.myAds),
                    ),
                    ProfileMenuItem(
                      label: 'Blocked users',
                      subtitle: 'People you blocked',
                      icon: LucideIcons.ban,
                      onTap: () => context.push(AppRoutes.blockedUsers),
                    ),
                  ],
                  if (AppConfig.useApi)
                    ProfileMenuItem(
                      label: 'Event tickets',
                      subtitle: 'Purchased tickets',
                      icon: LucideIcons.ticket,
                      onTap: () => context.push(AppRoutes.profileTickets),
                    ),
                ],
              ),
              const ProfileSectionTitle(title: 'Notifications'),
              ProfileMenuGroup(
                items: [
                  if (AppConfig.useApi)
                    ProfileMenuItem(
                      label: 'Inbox',
                      subtitle: 'Order and account alerts',
                      icon: LucideIcons.inbox,
                      onTap: () => context.push(AppRoutes.profileInbox),
                    ),
                  ProfileMenuItem(
                    label: 'Order updates',
                    subtitle: 'Delivery and status alerts',
                    icon: LucideIcons.bell,
                    showChevron: false,
                    trailing: Switch.adaptive(
                      value: profile.preferences.orderUpdates,
                      activeTrackColor: AppColors.homeNavActive,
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
                      activeTrackColor: AppColors.homeNavActive,
                      onChanged: ref
                          .read(profileProvider.notifier)
                          .toggleOffersAndDeals,
                    ),
                  ),
                ],
              ),
              const ProfileSectionTitle(title: 'Gloxal'),
              ProfileMenuGroup(
                items: [
                  ProfileMenuItem(
                    label: 'Share the app',
                    subtitle: 'Invite friends to Gloxal',
                    icon: LucideIcons.share2,
                    onTap: () => shareLink(
                      context,
                      message: 'Shop from stores near you on Gloxal.',
                      link: ShareLinks.app,
                    ),
                  ),
                  ProfileMenuItem(
                    label: 'Sell on Gloxal',
                    subtitle: 'List your shop or business',
                    icon: LucideIcons.store,
                    onTap: _openSellOnGloxal,
                  ),
                ],
              ),
              if (kDebugMode) ...[
                const ProfileSectionTitle(title: 'Developer'),
                ProfileMenuGroup(
                  items: [
                    ProfileMenuItem(
                      label: 'Preview Premium',
                      subtitle: 'Debug builds only',
                      icon: LucideIcons.flaskConical,
                      showChevron: false,
                      trailing: Switch.adaptive(
                        value: isPremium,
                        activeTrackColor: AppColors.homeNavActive,
                        onChanged: ref
                            .read(premiumOverrideProvider.notifier)
                            .set,
                      ),
                    ),
                  ],
                ),
              ],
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
                  ProfileMenuItem(
                    label: 'Privacy Policy',
                    icon: LucideIcons.lock,
                    onTap: () => LegalDocumentScreen.open(
                      context,
                      LegalDocument.privacy,
                    ),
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
                    onTap: () => _confirmLogout(context),
                  ),
                ],
              ),
              VGapPx(8),
              const PoweredByDevInDays(),
            ],
          ),
        ),
      ),
    );
  }
}
