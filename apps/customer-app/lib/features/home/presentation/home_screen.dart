import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'widgets/home_ai_card.dart';
import 'widgets/home_category_row.dart';
import 'widgets/home_feed_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_cards.dart';
import 'widgets/home_quick_actions.dart';
import 'widgets/home_quick_searches.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_shop_id_field.dart';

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
    final userName = onboarding.fullName;

    final categories = [
      HomeCategoryItem(
        icon: LucideIcons.store,
        label: 'Shop',
        iconColor: AppColors.categoryShop,
        iconBgColor: AppColors.categoryShopBg,
        onTap: () => context.push(AppRoutes.shopsNearYou),
      ),
      HomeCategoryItem(
        icon: LucideIcons.wrench,
        label: 'Services',
        iconColor: AppColors.categoryServices,
        iconBgColor: AppColors.categoryServicesBg,
        onTap: () => context.push(AppRoutes.urbanServices),
      ),
      HomeCategoryItem(
        icon: LucideIcons.briefcase,
        label: 'Jobs',
        iconColor: AppColors.categoryJobs,
        iconBgColor: AppColors.categoryJobsBg,
        onTap: () => context.push(AppRoutes.jobsNearYou),
      ),
      HomeCategoryItem(
        icon: LucideIcons.utensils,
        label: 'Food',
        iconColor: AppColors.categoryFood,
        iconBgColor: AppColors.categoryFoodBg,
        onTap: () => context.push(AppRoutes.punjabiDhaba),
      ),
      HomeCategoryItem(
        icon: LucideIcons.ticket,
        label: 'Fun',
        iconColor: AppColors.categoryFun,
        iconBgColor: AppColors.categoryFunBg,
        onTap: () => _showComingSoon(context, 'Fun & events'),
      ),
      HomeCategoryItem(
        icon: LucideIcons.building2,
        label: 'Stay',
        iconColor: AppColors.categoryStay,
        iconBgColor: AppColors.categoryStayBg,
        onTap: () => _showComingSoon(context, 'Hotels & stays'),
      ),
      HomeCategoryItem(
        icon: LucideIcons.layoutGrid,
        label: 'More',
        iconColor: AppColors.textSecondary,
        iconBgColor: AppColors.background,
        onTap: () => _showComingSoon(context, 'More categories'),
      ),
    ];

    return Container(
      color: AppColors.homeBg,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      AppColors.homeNavActive.withValues(alpha: 0.06),
                      AppColors.homeBg,
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    HomeTopBar(userName: userName),
                    VGapPx(12),
                    HomeQuickActions(
                      onEmergencyTap: () =>
                          _showComingSoon(context, 'Emergency helpline'),
                      onMedicalTap: () => context.push(AppRoutes.shopsNearYou),
                      onLateNightTap: () =>
                          context.push(AppRoutes.punjabiDhaba),
                      onSecondHandTap: () =>
                          _showComingSoon(context, 'Second hand marketplace'),
                    ),
                    VGapPx(14),
                    HomeSearchBar(
                      location: location,
                      onSearchTap: () => _openSearch(context),
                    ),
                    VGapPx(12),
                    HomeAiCard(onTap: () => _openSearch(context)),
                  ],
                ),
              ),
              VGapPx(18),
              const HomeSectionLabel(
                title: 'Explore',
                subtitle: 'Everything you need, one tap away',
              ),
              VGapPx(12),
              HomeCategoryRow(items: categories),
              VGapPx(18),
              HomePromoCards(
                onNearYouTap: () => context.push(AppRoutes.shopsNearYou),
                onGoBeyondTap: () => _openSearchTab(context),
              ),
              VGapPx(18),
              HomeQuickSearches(onSearchTap: (_) => _openSearch(context)),
              VGapPx(14),
              HomeShopIdField(
                onTap: () => _showComingSoon(context, 'Shop ID lookup'),
              ),
              VGapPx(22),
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
