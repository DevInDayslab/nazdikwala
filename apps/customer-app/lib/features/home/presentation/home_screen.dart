import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'widgets/home_category_row.dart';
import 'widgets/home_explore_header.dart';
import 'widgets/home_feed_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_cards.dart';
import 'widgets/home_search_bar.dart';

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
    final city = onboarding.city.isNotEmpty ? onboarding.city : 'Bhopal';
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

    final r = context.r;

    return Container(
      color: AppColors.homeBg,
      child: SafeArea(
        bottom: false,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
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
                child: const HomeTopBar(),
              ),
            ),
            PinnedHeaderSliver(
              child: ColoredBox(
                color: AppColors.homeBg,
                child: Padding(
                  padding: EdgeInsets.only(top: r.rh(12), bottom: r.rh(12)),
                  child: HomeSearchBar(onSearchTap: () => _openSearch(context)),
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: HomeExploreHeaderDelegate(
                items: categories,
                maxExtent: HomeExploreHeaderDelegate.maxExtentFor(context),
                minExtent: HomeCategoryStrip.heightFor(context),
              ),
            ),
            SliverToBoxAdapter(
              child: Column(
                children: [
                  VGapPx(18),
                  HomePromoCards(
                    onNearYouTap: () => context.push(AppRoutes.shopsNearYou),
                    onGoBeyondTap: () => _openSearchTab(context),
                  ),
                  VGapPx(18),
                  HomeFeedSection(
                    city: city,
                    onSellersSeeAll: () => context.push(AppRoutes.shopsNearYou),
                    onProductsSeeAll: () => _openSearch(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
