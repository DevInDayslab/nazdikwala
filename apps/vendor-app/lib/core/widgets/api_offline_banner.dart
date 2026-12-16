import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../network/api_availability.dart';
import '../network/api_client.dart';
import '../network/api_connectivity_recovery.dart';
import '../theme/app_colors.dart';

/// Delay showing the banner so sub-second false positives on resume do not flash.
const apiOfflineBannerDebounce = Duration(milliseconds: 1200);

class ApiOfflineBannerHost extends ConsumerStatefulWidget {
  const ApiOfflineBannerHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ApiOfflineBannerHost> createState() =>
      _ApiOfflineBannerHostState();
}

class _ApiOfflineBannerHostState extends ConsumerState<ApiOfflineBannerHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      recoverApiConnectivity(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(apiConnectivityRecoveryProvider);
    // [child] (the navigator) keeps a fixed slot: reparenting it trips
    // InheritedElement._dependents.
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 72,
          child: const _ApiOfflineBannerSlot(),
        ),
      ],
    );
  }
}

class _ApiOfflineBannerSlot extends ConsumerStatefulWidget {
  const _ApiOfflineBannerSlot();

  @override
  ConsumerState<_ApiOfflineBannerSlot> createState() =>
      _ApiOfflineBannerSlotState();
}

class _ApiOfflineBannerSlotState extends ConsumerState<_ApiOfflineBannerSlot> {
  Timer? _debounce;
  var _showBanner = false;
  late final ApiAvailability _availability;

  @override
  void initState() {
    super.initState();
    _availability = ref.read(apiAvailabilityProvider);
    _availability.addListener(_onAvailabilityChanged);
    _onAvailabilityChanged();
  }

  @override
  void dispose() {
    _availability.removeListener(_onAvailabilityChanged);
    _debounce?.cancel();
    super.dispose();
  }

  void _onAvailabilityChanged() {
    _onUnreachableChanged(_availability.isUnreachable);
  }

  void _onUnreachableChanged(bool unreachable) {
    if (unreachable) {
      if (_showBanner) return;
      if (_debounce?.isActive ?? false) return;
      _debounce = Timer(apiOfflineBannerDebounce, () {
        if (!mounted) return;
        if (!_availability.isUnreachable) return;
        setState(() => _showBanner = true);
      });
      return;
    }
    _debounce?.cancel();
    _debounce = null;
    if (_showBanner) {
      setState(() => _showBanner = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_showBanner) return const SizedBox.shrink();
    return const ApiOfflineBanner();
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
      color: AppColors.vendorDark,
      elevation: 6,
      borderRadius: BorderRadius.circular(18),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            const Icon(
              LucideIcons.wifiOff,
              size: 22,
              color: AppColors.brandOrange,
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No connection',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    "Can't reach Gloxal right now",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              key: const Key('api_offline_retry'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.vendorDark,
                minimumSize: const Size(72, 40),
              ),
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
    );
  }
}
