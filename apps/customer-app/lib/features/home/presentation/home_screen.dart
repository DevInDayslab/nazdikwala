import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'widgets/home_feed_section.dart';
import 'widgets/home_landing_section.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openSearch(BuildContext context) {
    context.push(AppRoutes.search);
  }

  void _openSearchTab(BuildContext context) {
    context.go(AppRoutes.search);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarding = ref.watch(onboardingProvider);
    final city = onboarding.city;
    final location = city.isNotEmpty ? '$city, MP' : 'Bhopal, MP';

    return Container(
      color: AppColors.homeBg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              HomeLandingSection(
                location: location,
                onSearchTap: () => _openSearch(context),
                onLocationTap: () =>
                    _showComingSoon(context, 'Change location'),
                onShopIdTap: () =>
                    _showComingSoon(context, 'Shop ID lookup'),
                onScanQrTap: () => _showComingSoon(context, 'QR scan'),
                onNearYouTap: () => context.push(AppRoutes.shopsNearYou),
                onGoBeyondTap: () => _openSearchTab(context),
                onQuickSearchTap: (_) => _openSearch(context),
                onComingSoon: (feature) => _showComingSoon(context, feature),
              ),
              HomeFeedSection(
                city: city,
                onSellersSeeAll: () => context.push(AppRoutes.shopsNearYou),
                onProductsSeeAll: () => _openSearch(context),
                onBrandsSeeAll: () => _openSearch(context),
                onBrandTap: (_) => _openSearch(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
