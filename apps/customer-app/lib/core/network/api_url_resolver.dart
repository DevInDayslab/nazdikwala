import '../config/device_config.dart';

/// Turns API-relative media paths into absolute URLs for [Image.network].
abstract final class ApiUrlResolver {
  static String? resolve(String? value) {
    if (value == null || value.trim().isEmpty) return null;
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
