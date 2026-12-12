import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

/// Plays the Late Night intro: the moon button grows into a full-screen
/// night card (stars, moon, title), [onNavigate] runs underneath while the
/// card covers the screen, then the card fades away to reveal the page.
///
/// [origin] is the key of the button the card grows out of. Falls back to
/// calling [onNavigate] directly when animations are disabled (system
/// "reduce motion") or the button can't be measured.
Future<void> playLateNightIntro(
  BuildContext context, {
  required GlobalKey origin,
  required VoidCallback onNavigate,
}) async {
  final box = origin.currentContext?.findRenderObject() as RenderBox?;
  if (MediaQuery.disableAnimationsOf(context) || box == null || !box.attached) {
    onNavigate();
    return;
  }
  final from = box.localToGlobal(Offset.zero) & box.size;
  final overlay = Overlay.of(context, rootOverlay: true);

  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _LateNightIntro(
      from: from,
      onNavigate: onNavigate,
      onDone: () => entry.remove(),
    ),
  );
  overlay.insert(entry);
}

class _LateNightIntro extends StatefulWidget {
  const _LateNightIntro({
    required this.from,
    required this.onNavigate,
    required this.onDone,
  });

  final Rect from;
  final VoidCallback onNavigate;
  final VoidCallback onDone;

  @override
  State<_LateNightIntro> createState() => _LateNightIntroState();
}

class _LateNightIntroState extends State<_LateNightIntro>
    with SingleTickerProviderStateMixin {
  static const _duration = Duration(milliseconds: 2600);

  /// Push the page while the card fully covers the screen, so its first
  /// (heavier) frames are hidden behind the hold.
  static const _navigateAt = 0.6;

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _duration,
  );

  /// Card growth: fast launch, long soft landing.
  late final Animation<double> _grow = CurvedAnimation(
    parent: _c,
    curve: const Interval(0, 0.2, curve: Curves.easeInOutCubicEmphasized),
  );

  /// Moon and text settle in as the card lands.
  late final Animation<double> _reveal = CurvedAnimation(
    parent: _c,
    curve: const Interval(0.1, 0.3, curve: Curves.easeOutCubic),
  );

  /// Whole overlay dissolves to reveal the page.
  late final Animation<double> _opacity = Tween<double>(begin: 1, end: 0)
      .animate(
        CurvedAnimation(
          parent: _c,
          curve: const Interval(0.84, 1, curve: Curves.easeOut),
        ),
      );

  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _c
      ..addListener(() {
        if (!_navigated && _c.value >= _navigateAt) {
          _navigated = true;
          widget.onNavigate();
        }
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final full = Offset.zero & size;
    final startRadius = widget.from.shortestSide / 2;
    final endRadius = MediaQuery.paddingOf(context).top > 40 ? 48.0 : 0.0;

    // Built once; per frame only the clip, transforms and fade change.
    // Material gives the text a real style (no debug yellow underlines).
    final scene = RepaintBoundary(
      child: Material(
        type: MaterialType.transparency,
        child: _NightScene(reveal: _reveal, twinkle: _c, size: size),
      ),
    );

    return IgnorePointer(
      child: FadeTransition(
        opacity: _opacity,
        child: AnimatedBuilder(
          animation: _grow,
          child: scene,
          builder: (context, child) {
            final t = _grow.value;
            final rect = Rect.lerp(widget.from, full, t)!;
            final radius = startRadius + (endRadius - startRadius) * t;
            return Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(radius),
                    child: OverflowBox(
                      // Scene stays full-size; the growing clip reveals it.
                      alignment: Alignment(
                        // Keep the scene anchored to the screen, not the card.
                        rect.width >= size.width
                            ? 0
                            : ((size.width / 2 - rect.center.dx) /
                                      (size.width - rect.width) *
                                      -2)
                                  .clamp(-1.0, 1.0),
                        rect.height >= size.height
                            ? 0
                            : ((size.height / 2 - rect.center.dy) /
                                      (size.height - rect.height) *
                                      -2)
                                  .clamp(-1.0, 1.0),
                      ),
                      minWidth: size.width,
                      maxWidth: size.width,
                      minHeight: size.height,
                      maxHeight: size.height,
                      child: child,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NightScene extends StatelessWidget {
  const _NightScene({
    required this.reveal,
    required this.twinkle,
    required this.size,
  });

  final Animation<double> reveal;
  final Animation<double> twinkle;
  final Size size;

  @override
  Widget build(BuildContext context) {
    final title = GoogleFonts.figtree(
      fontSize: 30,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      letterSpacing: -0.6,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF070A24), AppColors.navy, Color(0xFF26307A)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _StarsPainter(twinkle: twinkle, reveal: reveal),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: Tween<double>(begin: 0.35, end: 1).animate(reveal),
                  child: RotationTransition(
                    turns: Tween<double>(begin: -0.12, end: 0).animate(reveal),
                    child: _Moon(motion: twinkle),
                  ),
                ),
                const SizedBox(height: 28),
                FadeTransition(
                  opacity: reveal,
                  child: SlideTransition(
                    position: Tween(
                      begin: const Offset(0, 0.35),
                      end: Offset.zero,
                    ).animate(reveal),
                    child: Column(
                      children: [
                        Text(
                          'AFTER HOURS',
                          style: GoogleFonts.figtree(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 3,
                            color: const Color(0xFFFFB37A),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text('The night is young.', style: title),
                        const SizedBox(height: 8),
                        Text(
                          'Your neighbourhood is still awake,\nand the deals just got better.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.figtree(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                        ),
                        const SizedBox(height: 22),
                        DecoratedBox(
                          decoration: ShapeDecoration(
                            color: AppColors.brandOrange.withValues(
                              alpha: 0.18,
                            ),
                            shape: const StadiumBorder(
                              side: BorderSide(color: AppColors.brandOrange),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            child: Text(
                              '🌙  Open past 10 PM · near you',
                              style: GoogleFonts.figtree(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFFFFB37A),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Moon that floats and sways with a breathing glow. Only transforms and
/// one opacity change per frame; the glow is a radial gradient, not a blur.
class _Moon extends StatelessWidget {
  const _Moon({required this.motion});

  final Animation<double> motion;

  @override
  Widget build(BuildContext context) {
    const moon = Icon(
      Icons.nightlight_round,
      size: 92,
      color: Color(0xFFFFE8A3),
    );
    return SizedBox(
      width: 150,
      height: 150,
      child: AnimatedBuilder(
        animation: motion,
        builder: (context, _) {
          final w = motion.value * math.pi * 2;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Glow kept inside the 150 box so it never spills.
              Transform.scale(
                scale: 0.9 + 0.1 * math.sin(w * 1.5),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0x40FFE8A3), Color(0x00FFE8A3)],
                      stops: [0.35, 1],
                    ),
                  ),
                  child: SizedBox.expand(),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -8 * math.sin(w)),
                child: Transform.rotate(
                  angle: 0.12 * math.sin(w * 0.8),
                  child: moon,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Twinkling star field in a single paint pass.
class _StarsPainter extends CustomPainter {
  _StarsPainter({required this.twinkle, required this.reveal})
    : super(repaint: Listenable.merge([twinkle, reveal]));

  final Animation<double> twinkle;
  final Animation<double> reveal;

  static const _stars = [
    (0.12, 0.10, 2.2),
    (0.80, 0.08, 1.6),
    (0.64, 0.18, 2.6),
    (0.26, 0.24, 1.4),
    (0.90, 0.30, 2.0),
    (0.08, 0.38, 1.8),
    (0.72, 0.42, 1.3),
    (0.40, 0.12, 1.5),
    (0.18, 0.62, 1.6),
    (0.86, 0.66, 2.1),
    (0.56, 0.74, 1.4),
    (0.10, 0.82, 2.0),
    (0.70, 0.88, 1.7),
    (0.34, 0.90, 1.3),
    (0.48, 0.30, 1.2),
    (0.94, 0.50, 1.5),
    (0.04, 0.56, 1.3),
    (0.60, 0.58, 1.1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final r = reveal.value;
    if (r <= 0) return;
    final paint = Paint()..color = Colors.white;
    for (var i = 0; i < _stars.length; i++) {
      final (x, y, rad) = _stars[i];
      final a =
          (0.35 + 0.65 * (0.5 + 0.5 * math.sin(twinkle.value * 18 + i * 1.7))) *
          r;
      paint.color = Colors.white.withValues(alpha: a);
      // Stars drift up slightly as they appear, for depth.
      canvas.drawCircle(
        Offset(x * size.width, y * size.height + 14 * (1 - r) * (rad / 2)),
        rad,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => false;
}
