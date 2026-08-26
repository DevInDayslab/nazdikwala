import 'package:url_launcher/url_launcher.dart';

Future<bool> launchPhoneCall(
  String? phone, {
  void Function(String message)? onError,
}) async {
  final normalized = phone?.trim();
  if (normalized == null || normalized.isEmpty) {
    onError?.call('Phone number not available');
    return false;
  }

  final uri = Uri(scheme: 'tel', path: normalized);
  if (!await canLaunchUrl(uri)) {
    onError?.call('Could not open phone app');
    return false;
  }

  final launched = await launchUrl(uri);
  if (!launched) {
    onError?.call('Could not open phone app');
  }
  return launched;
}
