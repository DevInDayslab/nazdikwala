import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/routes.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../data/explore_post.dart';
import '../../profile/presentation/premium_gate.dart';

void openPostShop(BuildContext context, PostShop shop) =>
    openShopDetail(context, shop.id);

/// Follows or unfollows a shop, which is the same as saving it as a favourite.
Future<void> toggleFollowShop(
  BuildContext context,
  WidgetRef ref,
  PostShop shop,
) async {
  if (!ref.read(onboardingProvider).isAuthenticated) {
    context.go(AppRoutes.welcome);
    return;
  }
  final notifier = ref.read(profileProvider.notifier);
  final following = ref
      .read(profileProvider)
      .favorites
      .any((f) => f.vendorId == shop.id);
  if (!following && !allowSave(context, ref, SaveKind.shop)) return;
  try {
    if (following) {
      await notifier.removeFavorite(shop.id);
    } else {
      await notifier.addFavorite(shop.id, name: shop.name);
    }
  } on Object {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Could not update follows. Try again.')),
      );
  }
}
