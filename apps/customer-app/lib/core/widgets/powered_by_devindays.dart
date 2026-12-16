import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

/// "Powered by DevInDays": the whole line opens devindays.com.
///
/// It eases in when it first appears, a soft orange light sweeps across the
/// brand name every few seconds, and it dips slightly under a finger. With
/// "reduce motion" on, it is a still line.
class PoweredByDevInDays extends StatefulWidget {
  const PoweredByDevInDays({super.key});

  static final _site = Uri.parse('https://www.devindays.com');

  @override
  State<PoweredByDevInDays> createState() => _PoweredByDevInDaysState();
}

class _PoweredByDevInDaysState extends State<PoweredByDevInDays>
    with TickerProviderStateMixin {
  static const _muted = Color(0xFF9CA3AF);
  static const _brand = Color(0xFF6B7280);
  static const _glow = Color(0xFFF26522);

  /// One full cycle: the sweep takes the first ~1.1 s, then it rests.
  late final AnimationController _shine = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  bool _pressed = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
      return;
    }
    _enter.forward().whenComplete(() {
      if (mounted) _shine.repeat();
    });
  }

  @override
  void dispose() {
    _shine.dispose();
    _enter.dispose();
    super.dispose();
  }

  Widget _brandName(TextStyle style) {
    return AnimatedBuilder(
      animation: _shine,
      builder: (context, child) {
        // The light travels left to right in the first quarter of the cycle.
        final t = (_shine.value / 0.23).clamp(0.0, 1.0);
        final centre = -0.3 + 1.6 * Curves.easeInOut.transform(t);
        return ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) => LinearGradient(
            colors: const [_brand, _glow, _brand],
            stops: [
              (centre - 0.18).clamp(0.0, 1.0),
              centre.clamp(0.0, 1.0),
              (centre + 0.18).clamp(0.0, 1.0),
            ],
          ).createShader(bounds),
          child: child,
        );
      },
      child: Text('DevInDays', style: style),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line = GoogleFonts.figtree(fontSize: 13, color: _muted);
    final brand = GoogleFonts.figtree(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: Colors.white,
      decoration: TextDecoration.underline,
      decorationColor: Colors.white,
      decorationThickness: 1,
    );

    return Semantics(
      link: true,
      label: 'Powered by DevInDays, opens devindays.com',
      child: GestureDetector(
        key: const Key('powered_by_devindays'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: () {
          setState(() => _pressed = false);
          launchUrl(
            PoweredByDevInDays._site,
            mode: LaunchMode.externalApplication,
          );
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _enter, curve: Curves.easeOut),
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.6), end: Offset.zero)
                    .animate(
                      CurvedAnimation(
                        parent: _enter,
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                child: AnimatedScale(
                  scale: _pressed ? 0.96 : 1,
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Powered by ', style: line),
                      _brandName(brand),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
