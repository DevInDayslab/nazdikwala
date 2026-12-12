import '../config/device_config.dart';

/// Turns API-relative media paths into absolute URLs for [Image.network].
abstract final class ApiUrlResolver {
  /// [resolve], asking our server for a copy no larger than [pixels] needs.
  /// The server rounds up to a few fixed sizes.
  static String? sized(String? value, int? pixels) {
    final url = resolve(value);
    if (url == null || pixels == null) return url;
    final ours =
        url.startsWith(DeviceConfig.apiBaseUrl) &&
        (url.contains('/v1/media/') || url.contains('/static/'));
    if (!ours) return url;
    return '$url${url.contains('?') ? '&' : '?'}w=$pixels';
  }

  static String? resolve(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    // The stock catalogue files are flat colour squares, not photos: treat
    // them as no picture so the usual placeholder shows.
    if (value.contains('/static/master-catalog/')) return null;
    final trimmed = value.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('assets/')) return trimmed;

    final base = DeviceConfig.apiBaseUrl.replaceAll(RegExp(r'/$'), '');
    if (trimmed.startsWith('/')) {
      return '$base$trimmed';
    }
    return '$base/$trimmed';
  }
}
