import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/device_config.dart';
import '../network/api_availability.dart';
import '../network/api_client.dart';
import '../theme/app_colors.dart';

class ApiOfflineBannerHost extends StatelessWidget {
  const ApiOfflineBannerHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Keep [child] (the navigator) in a fixed slot. Toggling a sibling
    // above it reparents overlays and trips InheritedElement._dependents.
    return Column(
      children: [
        const _ApiOfflineBannerSlot(),
        Expanded(child: child),
      ],
    );
  }
}

class _ApiOfflineBannerSlot extends ConsumerWidget {
  const _ApiOfflineBannerSlot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final availability = ref.watch(apiAvailabilityProvider);
    return ListenableBuilder(
      listenable: availability,
      builder: (context, _) {
        if (!availability.isUnreachable) return const SizedBox.shrink();
        return const ApiOfflineBanner();
      },
    );
  }
}

class ApiOfflineBanner extends ConsumerStatefulWidget {
  const ApiOfflineBanner({super.key});

  @override
  ConsumerState<ApiOfflineBanner> createState() => _ApiOfflineBannerState();
}

class _ApiOfflineBannerState extends ConsumerState<ApiOfflineBanner> {
  var _probing = false;

  Future<void> _retry() async {
    if (_probing) return;
    setState(() => _probing = true);
    try {
      await ref.read(apiClientProvider).probeHealth();
    } finally {
      if (mounted) setState(() => _probing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('api_offline_banner'),
      color: AppColors.errorBg,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      apiUnreachableMessage,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        height: 1.3,
                      ),
                    ),
                    if (DeviceConfig.isLocalDevApi) ...[
                      const SizedBox(height: 2),
                      const Text(
                        'Keep the backend running, then tap Retry.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                key: const Key('api_offline_retry'),
                onPressed: _probing ? null : _retry,
                child: _probing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
