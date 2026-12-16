import 'package:flutter/services.dart';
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

  // No canLaunchUrl check: it answers false for tel: unless the scheme is
  // declared in the platform manifests, even on phones that can call.
  var launched = false;
  try {
    launched = await launchUrl(Uri(scheme: 'tel', path: normalized));
  } on PlatformException {
    launched = false;
  }
  if (!launched) {
    onError?.call('Could not open phone app');
  }
  return launched;
}
