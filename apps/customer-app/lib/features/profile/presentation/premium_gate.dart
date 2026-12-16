import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/platform_features.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../discovery/application/discovery_radius.dart';
import '../../events/application/saved_events_provider.dart';
import '../application/profile_provider.dart';

/// What a free account can save only [kFreeSaveLimit] of, each counted alone.
enum SaveKind { shop, product, event }

int _savedCount(WidgetRef ref, SaveKind kind) => switch (kind) {
  SaveKind.shop => ref.read(profileProvider).favorites.length,
  SaveKind.product => ref.read(profileProvider).wishlist.length,
  SaveKind.event => ref.read(savedEventsProvider).length,
};

/// Call before adding a save (never before removing one). False means the free
/// limit is reached and the upgrade sheet is showing.
bool allowSave(BuildContext context, WidgetRef ref, SaveKind kind) {
  if (ref.read(isPremiumProvider) || !canBuyPremium) return true;
  if (_savedCount(ref, kind) < kFreeSaveLimit) return true;
  _showLimitSheet(context, kind);
  return false;
}

Future<void> _showLimitSheet(BuildContext context, SaveKind kind) {
  final router = GoRouter.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    builder: (sheet) {
      final r = sheet.r;
      Widget benefit(IconData icon, String text) => Padding(
        padding: EdgeInsets.only(top: r.rh(12)),
        child: Row(
          children: [
            Icon(icon, size: r.sp(18), color: AppColors.brandOrange),
            SizedBox(width: r.rw(12)),
            Expanded(
              child: Text(
                text,
                style: AppText.label(sheet, color: AppColors.navy),
              ),
            ),
          ],
        ),
      );

      return SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.all(r.rw(24)),
              decoration: const BoxDecoration(gradient: premiumGradient),
              child: Column(
                children: [
                  const PremiumCrown(size: 56),
                  SizedBox(height: r.rh(14)),
                  Text(
                    'You’ve saved $kFreeSaveLimit ${kind.name}s',
                    textAlign: TextAlign.center,
                    style: AppText.title(sheet, color: Colors.white),
                  ),
                  SizedBox(height: r.rh(6)),
                  Text(
                    'That’s the free limit. Go Premium to save as many as you like.',
                    textAlign: TextAlign.center,
                    style: AppText.label(sheet, color: Colors.white70),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(24),
                  r.rh(8),
                  r.rw(24),
                  r.rh(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    benefit(
                      LucideIcons.heart,
                      'Unlimited saved shops, products and events',
                    ),
                    benefit(LucideIcons.mapPin, 'Shops up to 50 km away'),
                    benefit(
                      LucideIcons.chartLine,
                      'Price history and seller comparison',
                    ),
                    SizedBox(height: r.rh(20)),
                    FilledButton(
                      key: const Key('premium-limit-upgrade'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brandOrange,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () {
                        Navigator.of(sheet).pop();
                        router.push(AppRoutes.profilePremium);
                      },
                      child: const Text('Go Premium'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(sheet).pop(),
                      child: const Text('Not now'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

const premiumGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF12184A), AppColors.searchPremiumPurple],
);

/// The gold crown that marks every Premium prompt.
class PremiumCrown extends StatelessWidget {
  const PremiumCrown({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final side = context.r.rw(size);
    return Container(
      width: side,
      height: side,
      decoration: const BoxDecoration(
        color: Color(0x26FFE08A),
        shape: BoxShape.circle,
      ),
      child: Icon(
        LucideIcons.crown,
        size: side * 0.52,
        color: const Color(0xFFFFE08A),
      ),
    );
  }
}

/// Crown beside the header chat button. Hidden once the account is Premium.
class PremiumHeaderButton extends ConsumerStatefulWidget {
  const PremiumHeaderButton({super.key});

  @override
  ConsumerState<PremiumHeaderButton> createState() =>
      _PremiumHeaderButtonState();
}

class _PremiumHeaderButtonState extends ConsumerState<PremiumHeaderButton>
    with SingleTickerProviderStateMixin {
  late final _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    _timer = null;
    if (MediaQuery.disableAnimationsOf(context)) {
      _shine.reset();
      return;
    }
    // One soft shimmer now and then; the button itself holds still.
    _timer = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _shine.forward(from: 0),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(isPremiumProvider) || !canBuyPremium) {
      return const SizedBox.shrink();
    }
    final r = context.r;
    // Same sizes as MessagesIconButton, so the two sit as a pair.
    final visualSize = r.rw(34);
    final tapSize = visualSize < 48 ? 48.0 : visualSize;
    final radius = BorderRadius.circular(r.radiusMd);

    return Semantics(
      label: 'Go Premium',
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('premium-header-button'),
          onTap: () => context.push(AppRoutes.profilePremium),
          borderRadius: radius,
          child: SizedBox(
            width: tapSize,
            height: tapSize,
            child: Center(
              child: Container(
                width: visualSize,
                height: visualSize,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: premiumGradient,
                  borderRadius: radius,
                  border: Border.all(color: const Color(0x66FFE08A)),
                ),
                child: AnimatedBuilder(
                  animation: _shine,
                  // Only the crown's own colour moves: a light passes over it.
                  builder: (context, icon) {
                    final x = Curves.easeInOut.transform(_shine.value) * 4 - 2;
                    return ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (bounds) => LinearGradient(
                        begin: Alignment(x - 1, -0.3),
                        end: Alignment(x + 1, 0.3),
                        colors: const [
                          Color(0xFFFFE08A),
                          Colors.white,
                          Color(0xFFFFE08A),
                        ],
                      ).createShader(bounds),
                      child: icon,
                    );
                  },
                  child: Icon(LucideIcons.crown, size: r.sp(18)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
