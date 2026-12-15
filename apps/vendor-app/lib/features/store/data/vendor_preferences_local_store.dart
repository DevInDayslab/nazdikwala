import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import '../domain/vendor_notification_preferences.dart';

const vendorNotificationPreferencesStorageKey =
    'vendor_notification_preferences';

class VendorPreferencesLocalStore {
  VendorPreferencesLocalStore(this._prefs);

  final SharedPreferences _prefs;

  VendorNotificationPreferences load() {
    final raw = _prefs.getString(vendorNotificationPreferencesStorageKey);
    if (raw == null || raw.isEmpty) {
      return const VendorNotificationPreferences();
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return VendorNotificationPreferences.fromJson(json);
    } on FormatException {
      return const VendorNotificationPreferences();
    }
  }

  Future<void> save(VendorNotificationPreferences preferences) {
    return _prefs.setString(
      vendorNotificationPreferencesStorageKey,
      jsonEncode(preferences.toJson()),
    );
  }
}

final vendorPreferencesLocalStoreProvider =
    Provider<VendorPreferencesLocalStore>(
      (ref) =>
          VendorPreferencesLocalStore(ref.watch(sharedPreferencesProvider)),
    );
