import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_connectivity_recovery.dart';
import '../../../core/network/chat_sse_client.dart';
import '../../dashboard/application/dashboard_provider.dart';
import '../application/orders_provider.dart';

class VendorOpsSyncNotifier extends Notifier<bool> {
  ChatSseClient? _sse;
  Timer? _fallback;

  @override
  bool build() {
    ref.onDispose(() {
      _fallback?.cancel();
      unawaited(_sse?.dispose());
    });
    return false;
  }

  Future<void> start() async {
    if (!AppConfig.useApi) return;
    await _sse?.dispose();
    _setFallback(true);
    final client = ChatSseClient(
      ref.read(tokenStorageProvider),
      availability: ref.read(apiAvailabilityProvider),
    );
    _sse = client;
    await client.connect(
      path: '/v1/vendors/me/events',
      onEvent: _onEvent,
      onStatus: (connected) {
        state = connected;
        _setFallback(!connected);
      },
    );
  }

  Future<void> refreshAll() async {
    await ensureApiReachable(ref);
    await Future.wait([
      ref.read(ordersProvider.notifier).refresh(),
      ref.read(dashboardProvider.notifier).refresh(),
    ]);
  }

  void _setFallback(bool enabled) {
    _fallback?.cancel();
    _fallback = null;
    if (!enabled) return;
    _fallback = Timer.periodic(const Duration(seconds: 30), (_) {
      if (ref.read(apiAvailabilityProvider).isUnreachable) return;
      unawaited(refreshAll());
    });
  }

  void _onEvent(Map<String, dynamic> event) {
    final type = event['type'] as String?;
    final orderId = event['orderId'] as String?;
    if (orderId == null || orderId.isEmpty) return;
    if (type != 'order.created' && type != 'order.updated') return;
    unawaited(_syncOrder(orderId));
  }

  Future<void> _syncOrder(String orderId) async {
    await ref.read(ordersProvider.notifier).syncRemoteOrder(orderId);
  }
}

final vendorOpsSyncProvider = NotifierProvider<VendorOpsSyncNotifier, bool>(
  VendorOpsSyncNotifier.new,
);
