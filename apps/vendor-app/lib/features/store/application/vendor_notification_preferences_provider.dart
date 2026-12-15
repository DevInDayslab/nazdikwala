import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/vendor_preferences_local_store.dart';
import '../domain/vendor_notification_preferences.dart';

class VendorNotificationPreferencesNotifier
    extends Notifier<VendorNotificationPreferences> {
  VendorPreferencesLocalStore get _store =>
      ref.read(vendorPreferencesLocalStoreProvider);

  @override
  VendorNotificationPreferences build() => _store.load();

  Future<void> _persist(VendorNotificationPreferences next) async {
    state = next;
    await _store.save(next);
  }

  Future<void> setNewOrderPushNotifications(bool enabled) {
    return _persist(state.copyWith(newOrderPushNotifications: enabled));
  }

  Future<void> setNewOrderInAppPopups(bool enabled) {
    return _persist(state.copyWith(newOrderInAppPopups: enabled));
  }
}

final vendorNotificationPreferencesProvider =
    NotifierProvider<
      VendorNotificationPreferencesNotifier,
      VendorNotificationPreferences
    >(VendorNotificationPreferencesNotifier.new);
