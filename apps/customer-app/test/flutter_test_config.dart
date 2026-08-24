import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppConfig.useApiOverride = false;
  await testMain();
}
