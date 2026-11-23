import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'api_client.dart';

/// Wait before auto-probing so transient resume/radio wake failures can clear.
const apiAutoProbeDelay = Duration(seconds: 2);

/// Immediately probe `/health` (e.g. on app resume).
void recoverApiConnectivity(WidgetRef ref) {
  if (!AppConfig.useApi) return;
  unawaited(ref.read(apiClientProvider).probeHealth());
}

/// Clears a stale offline circuit before user-initiated or resume refreshes.
Future<void> ensureApiReachable(Ref ref) async {
  if (!AppConfig.useApi) return;
  final availability = ref.read(apiAvailabilityProvider);
  if (!availability.isUnreachable) return;
  await ref.read(apiClientProvider).probeHealth();
}

/// When the API circuit opens, debounce a background probe without user Retry.
final apiConnectivityRecoveryProvider = Provider<void>((ref) {
  if (!AppConfig.useApi) return;

  final availability = ref.watch(apiAvailabilityProvider);
  final client = ref.read(apiClientProvider);
  Timer? probeTimer;

  void scheduleProbe() {
    probeTimer?.cancel();
    if (!availability.isUnreachable) return;
    probeTimer = Timer(apiAutoProbeDelay, () {
      unawaited(client.probeHealth());
    });
  }

  void onAvailabilityChanged() {
    if (availability.isUnreachable) {
      scheduleProbe();
    } else {
      probeTimer?.cancel();
    }
  }

  availability.addListener(onAvailabilityChanged);
  if (availability.isUnreachable) {
    scheduleProbe();
  }

  ref.onDispose(() {
    probeTimer?.cancel();
    availability.removeListener(onAvailabilityChanged);
  });
});
