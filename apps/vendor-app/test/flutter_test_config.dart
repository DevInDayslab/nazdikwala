import 'dart:async';

import 'package:vendor_app/core/config/app_config.dart';

/// Disables live API calls during widget tests (preview data + local persistence).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppConfig.useApi = false;
  await testMain();
}
