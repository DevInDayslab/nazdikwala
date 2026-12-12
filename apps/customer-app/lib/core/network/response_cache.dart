import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CachedResponse {
  const CachedResponse(this.body, this.etag, this.savedAt);

  final String body;
  final String? etag;
  final DateTime savedAt;
}

/// Disk cache for public browse endpoints, so screens open with the last known
/// data at once (and on a poor network) while a fresh copy is fetched.
class ResponseCache {
  ResponseCache(this._prefs);

  static const _prefix = 'rc:';
  static const _maxEntries = 60;
  static const _maxBodyLength = 200 * 1024;

  /// Served without asking the server again.
  static const freshFor = Duration(seconds: 30);

  /// Older than this is too old to show.
  static const usableFor = Duration(hours: 24);

  static final _cacheable = RegExp(
    r'^/v1/(discovery(/trending)?|categories|ads/placements/[^/]+|products/[^/]+|vendors/(?!me(/|$)).+)$',
  );

  final SharedPreferences _prefs;
  DateTime _staleBefore = DateTime.fromMillisecondsSinceEpoch(0);

  /// Ticks when a background refresh brought different data.
  final revision = ValueNotifier<int>(0);

  static bool isCacheable(String path) => _cacheable.hasMatch(path);

  static String keyFor(String path, Map<String, dynamic>? query) {
    final names = [...?query?.keys]..sort();
    final parts = [
      for (final name in names)
        // ~100 m: GPS jitter should still hit the same entry.
        name == 'lat' || name == 'lng'
            ? '$name=${(query![name] as num).toStringAsFixed(3)}'
            : '$name=${query![name]}',
    ];
    return '$path?${parts.join('&')}';
  }

  CachedResponse? read(String key) {
    final raw = _prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      final entry = jsonDecode(raw) as List<dynamic>;
      final savedAt = DateTime.fromMillisecondsSinceEpoch(entry[0] as int);
      if (DateTime.now().difference(savedAt) > usableFor) return null;
      return CachedResponse(entry[2] as String, entry[1] as String?, savedAt);
    } on Object {
      return null;
    }
  }

  bool isFresh(CachedResponse entry) =>
      entry.savedAt.isAfter(_staleBefore) &&
      DateTime.now().difference(entry.savedAt) < freshFor;

  Future<void> write(String key, String body, String? etag) async {
    if (body.length > _maxBodyLength) return;
    await _prefs.setString(
      '$_prefix$key',
      jsonEncode([DateTime.now().millisecondsSinceEpoch, etag, body]),
    );
    await _trim();
  }

  Future<void> _trim() async {
    final keys = _prefs.getKeys().where((k) => k.startsWith(_prefix)).toList();
    if (keys.length <= _maxEntries) return;
    // Entries start with "[<millis>," so the text sorts by age.
    keys.sort((a, b) => _prefs.getString(a)!.compareTo(_prefs.getString(b)!));
    for (final key in keys.take(keys.length - _maxEntries)) {
      await _prefs.remove(key);
    }
  }

  /// Something changed on the server: show cached data but check it again.
  void markStale() => _staleBefore = DateTime.now();

  Future<void> clear() async {
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(_prefix)) await _prefs.remove(key);
    }
  }
}
