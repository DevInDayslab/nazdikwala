import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../onboarding/data/shop_location_local_store.dart';
import '../domain/operating_hours.dart';

const operatingHoursStorageKey = 'vendor_operating_hours';

class OperatingHoursLocalStore {
  OperatingHoursLocalStore(this._prefs);

  final SharedPreferences _prefs;

  OperatingHoursConfig load() {
    final raw = _prefs.getString(operatingHoursStorageKey);
    if (raw == null || raw.isEmpty) {
      return OperatingHoursConfig.defaults();
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      return OperatingHoursConfig.fromJson(json);
    } on FormatException {
      return OperatingHoursConfig.defaults();
    }
  }

  Future<void> save(OperatingHoursConfig config) {
    return _prefs.setString(
      operatingHoursStorageKey,
      jsonEncode(config.toJson()),
    );
  }
}

final operatingHoursLocalStoreProvider = Provider<OperatingHoursLocalStore>((
  ref,
) {
  return OperatingHoursLocalStore(ref.watch(sharedPreferencesProvider));
});
