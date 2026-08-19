import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';

const searchRecentStorageKey = 'search_recent_queries';

class SearchLocalStore {
  SearchLocalStore(this._prefs);

  final SharedPreferences _prefs;

  /// Returns stored recents, or `null` when the user has never saved any.
  List<String>? loadRecent() {
    if (!_prefs.containsKey(searchRecentStorageKey)) {
      return null;
    }
    return _prefs.getStringList(searchRecentStorageKey) ?? const [];
  }

  Future<void> saveRecent(List<String> queries) {
    return _prefs.setStringList(searchRecentStorageKey, queries);
  }
}

final searchLocalStoreProvider = Provider<SearchLocalStore>((ref) {
  return SearchLocalStore(ref.watch(sharedPreferencesProvider));
});
