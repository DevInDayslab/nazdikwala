import '../config/device_config.dart';

/// Turns API-relative media paths into absolute URLs for [Image.network].
abstract final class ApiUrlResolver {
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
