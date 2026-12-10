import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/routes.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_category_row.dart';
import 'home_folder_tabs.dart';

List<HomeCategoryItem> homeCategoryItems(BuildContext context) {
  return [
    HomeCategoryItem(
      icon: LucideIcons.store,
      label: 'Shop',
      iconColor: AppColors.categoryShop,
      iconBgColor: AppColors.categoryShopBg,
      imageAsset: HomeCategoryAssets.shop,
      onTap: () => context.push(AppRoutes.shopsNearYou),
    ),
    HomeCategoryItem(
      icon: LucideIcons.wrench,
      label: 'Services',
      iconColor: AppColors.categoryServices,
      iconBgColor: AppColors.categoryServicesBg,
      imageAsset: HomeCategoryAssets.services,
      onTap: () => context.push(AppRoutes.urbanServices),
    ),
    HomeCategoryItem(
      icon: LucideIcons.briefcase,
      label: 'Jobs',
      iconColor: AppColors.categoryJobs,
      iconBgColor: AppColors.categoryJobsBg,
      imageAsset: HomeCategoryAssets.jobs,
      onTap: () => context.push(AppRoutes.jobsNearYou),
    ),
    HomeCategoryItem(
      icon: LucideIcons.utensils,
      label: 'Food',
      iconColor: AppColors.categoryFood,
      iconBgColor: AppColors.categoryFoodBg,
      imageAsset: HomeCategoryAssets.food,
      onTap: () =>
          context.push('${AppRoutes.shopsNearYou}?category=restaurant-food'),
    ),
    HomeCategoryItem(
      icon: LucideIcons.ticket,
      label: 'Fun',
      iconColor: AppColors.categoryFun,
      iconBgColor: AppColors.categoryFunBg,
      imageAsset: HomeCategoryAssets.fun,
      onTap: () => context.push(AppRoutes.localEvents),
    ),
    HomeCategoryItem(
      icon: LucideIcons.building2,
      label: 'Stay',
      iconColor: AppColors.categoryStay,
      iconBgColor: AppColors.categoryStayBg,
      imageAsset: HomeCategoryAssets.stay,
      onTap: () =>
          context.push('${AppRoutes.shopsNearYou}?category=hotels-stays'),
    ),
    HomeCategoryItem(
      icon: LucideIcons.ellipsis,
      label: 'More',
      iconColor: AppColors.textSecondary,
      iconBgColor: AppColors.background,
      onTap: () => context.go(AppRoutes.categories),
    ),
  ];
}

List<HomeFolderTab> homeFolderTabs(BuildContext context) {
  void comingSoon(String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature is coming soon')));
  }

  return [
    HomeFolderTab(
      label: 'Nearby Deals',
      imageAsset: HomeCategoryAssets.nearbyDeals,
      onTap: () => context.push(AppRoutes.shopsNearYou),
    ),
    HomeFolderTab(
      label: 'Global Search',
      imageAsset: HomeCategoryAssets.globalSearch,
      onTap: () => comingSoon('Global Search'),
    ),
    HomeFolderTab(
      label: 'Buy / Sell',
      imageAsset: HomeCategoryAssets.buySell,
      onTap: () => comingSoon('Buy / Sell'),
    ),
    HomeFolderTab(
      label: 'Favourites',
      imageAsset: HomeCategoryAssets.favourites,
      onTap: () => context.push(AppRoutes.profileWishlist),
    ),
    HomeFolderTab(
      label: 'Emergency Services',
      imageAsset: HomeCategoryAssets.emergency,
      onTap: () => comingSoon('Emergency Services'),
    ),
  ];
}
