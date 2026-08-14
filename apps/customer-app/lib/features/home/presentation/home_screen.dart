import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import 'widgets/home_ai_card.dart';
import 'widgets/home_category_card.dart';
import 'widgets/home_feed_section.dart';
import 'widgets/home_header.dart';
import 'widgets/home_promo_cards.dart';
import 'widgets/home_quick_searches.dart';
import 'widgets/home_search_bar.dart';
import 'widgets/home_shop_id_field.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final city = ref.watch(onboardingProvider).city;
    final location = city.isNotEmpty ? '$city, MP' : 'Bhopal, MP';

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            HomeHeader(location: location),
            VGapPx(16),
            const HomeSearchBar(),
            VGapPx(12),
            const HomeAiCard(),
            VGapPx(16),
            Padding(
              padding: r.screenPadding.copyWith(top: 0, bottom: 0),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: r.rh(10),
                crossAxisSpacing: r.rw(10),
                childAspectRatio: 0.92,
                children: const [
                  HomeCategoryCard(
                    icon: LucideIcons.store,
                    title: 'Shop',
                    subtitle: 'Products',
                    iconColor: AppColors.categoryShop,
                    iconBgColor: AppColors.categoryShopBg,
                  ),
                  HomeCategoryCard(
                    icon: LucideIcons.wrench,
                    title: 'Services',
                    subtitle: 'Book anything',
                    iconColor: AppColors.categoryServices,
                    iconBgColor: AppColors.categoryServicesBg,
                  ),
                  HomeCategoryCard(
                    icon: LucideIcons.briefcase,
                    title: 'Jobs',
                    subtitle: 'Find work',
                    iconColor: AppColors.categoryJobs,
                    iconBgColor: AppColors.categoryJobsBg,
                  ),
                  HomeCategoryCard(
                    icon: LucideIcons.utensils,
                    title: 'Food',
                    subtitle: 'Restaurants',
                    iconColor: AppColors.categoryFood,
                    iconBgColor: AppColors.categoryFoodBg,
                  ),
                  HomeCategoryCard(
                    icon: LucideIcons.ticket,
                    title: 'Fun',
                    subtitle: 'Events',
                    iconColor: AppColors.categoryFun,
                    iconBgColor: AppColors.categoryFunBg,
                  ),
                  HomeCategoryCard(
                    icon: LucideIcons.building2,
                    title: 'Stay',
                    subtitle: 'Hotels',
                    iconColor: AppColors.categoryStay,
                    iconBgColor: AppColors.categoryStayBg,
                  ),
                ],
              ),
            ),
            VGapPx(16),
            const HomePromoCards(),
            VGapPx(20),
            const HomeQuickSearches(),
            VGapPx(16),
            const HomeShopIdField(),
            VGapPx(24),
            HomeFeedSection(city: city),
          ],
        ),
      ),
    );
  }
}
