import 'dart:typed_data';

import '../network/api_url_resolver.dart';

/// In-memory cache for authenticated shop branding images loaded via API.
abstract final class ShopImageMemoryCache {
  static final Map<String, Uint8List> _bytes = <String, Uint8List>{};
  static final Map<String, Future<Uint8List>> _inFlight =
      <String, Future<Uint8List>>{};

  static String? resolveKey(String source) {
    final resolved = ApiUrlResolver.resolve(source) ?? source;
    if (!resolved.startsWith('http')) return null;
    return resolved;
  }

  static Uint8List? peek(String source) {
    final key = resolveKey(source);
    if (key == null) return null;
    return _bytes[key];
  }

  static Future<Uint8List> fetch(
    String source,
    Future<Uint8List> Function() load,
  ) async {
    final key = resolveKey(source);
    if (key == null) {
      throw StateError('Invalid image URL');
    }

    final cached = _bytes[key];
    if (cached != null) return cached;

    final pending = _inFlight[key];
    if (pending != null) return pending;

    final future = load().then((bytes) {
      _bytes[key] = bytes;
      _inFlight.remove(key);
      return bytes;
    });

    _inFlight[key] = future;
    return future;
  }

  static void clear() {
    _bytes.clear();
    _inFlight.clear();
  }
}
