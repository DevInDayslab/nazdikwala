import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_preferences.dart';
import '../../profile/application/profile_provider.dart';

const kFreeDiscoveryRadiusMeters = 1000;

/// Free users see this many shops at most; Premium has no limit.
const kFreeShopLimit = 10;

/// Saved shops, products and events a free account may keep, each.
const kFreeSaveLimit = 10;
const kPremiumDefaultRadiusMeters = 25000;
const kPremiumRadiusOptionsMeters = [5000, 10000, 15000, 25000, 50000];
const premiumRadiusPrefsKey = 'premium_radius_meters';

int clientDiscoveryRadius({
  required bool isPremium,
  required int premiumRadiusMeters,
}) {
  return isPremium ? premiumRadiusMeters : kFreeDiscoveryRadiusMeters;
}

int sanitizePremiumRadiusMeters(int? stored) {
  if (stored != null && kPremiumRadiusOptionsMeters.contains(stored)) {
    return stored;
  }
  return kPremiumDefaultRadiusMeters;
}

class PremiumRadiusNotifier extends Notifier<int> {
  @override
  int build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return sanitizePremiumRadiusMeters(prefs.getInt(premiumRadiusPrefsKey));
  }

  Future<void> setRadiusMeters(int meters) async {
    final next = sanitizePremiumRadiusMeters(meters);
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setInt(premiumRadiusPrefsKey, next);
  }
}

final premiumRadiusMetersProvider =
    NotifierProvider<PremiumRadiusNotifier, int>(PremiumRadiusNotifier.new);

/// The radius this user may search: their pick on Premium, else the free one.
final discoveryRadiusProvider = Provider<int>(
  (ref) => clientDiscoveryRadius(
    isPremium: ref.watch(isPremiumProvider),
    premiumRadiusMeters: ref.watch(premiumRadiusMetersProvider),
  ),
);
