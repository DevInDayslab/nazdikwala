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
    // The card floats over the screen, so nothing shifts when it appears.
    // [child] (the navigator) stays in a fixed slot: reparenting it trips
    // InheritedElement._dependents.
    final media = MediaQuery.of(context);
    return Stack(
      children: [
        Positioned.fill(child: widget.child),
        Positioned(
          left: 16,
          right: 16,
          // Clear of the bottom navigation and pinned action buttons.
          bottom: media.viewInsets.bottom > 0
              ? media.viewInsets.bottom + 12
              : media.padding.bottom + 84,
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
    final text = Theme.of(context).textTheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Material(
              key: const Key('api_offline_banner'),
              color: AppColors.navy,
              elevation: 10,
              shadowColor: AppColors.navy.withValues(alpha: 0.35),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.orange.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        LucideIcons.wifiOff,
                        size: 20,
                        color: AppColors.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No connection',
                            style: text.titleSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Showing saved results',
                            style: text.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      key: const Key('api_offline_retry'),
                      onPressed: _probing ? null : _retry,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.navy,
                        disabledBackgroundColor: Colors.white,
                        minimumSize: const Size(72, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        shape: const StadiumBorder(),
                      ),
                      child: _probing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.navy,
                              ),
                            )
                          : const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
