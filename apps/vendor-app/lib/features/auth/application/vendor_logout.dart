import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/cache/shop_image_memory_cache.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../presentation/auth_screen.dart';
import 'auth_provider.dart';

/// Ends the session on this device and returns to the login screen.
Future<void> signOutVendor(BuildContext context, WidgetRef ref) async {
  final navigator = Navigator.of(context);
  await unregisterVendorPushNotifications(ref);
  await ref.read(authRepositoryProvider).logout();
  await ref.read(vendorProfileLocalStoreProvider).clear();
  ShopImageMemoryCache.clear();
  ref.invalidate(authSessionProvider);
  ref.invalidate(myVendorProvider);
  if (!navigator.mounted) return;
  navigator.pushAndRemoveUntil(
    MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
    (_) => false,
  );
}
