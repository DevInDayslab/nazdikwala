import 'package:flutter/material.dart';

/// Centres [child] in the screen space left below where this sits, for content
/// inside a scroll view where [Center] has no height to work with.
class FillRemaining extends StatefulWidget {
  const FillRemaining({super.key, required this.child});

  final Widget child;

  @override
  State<FillRemaining> createState() => _FillRemainingState();
}

class _FillRemainingState extends State<FillRemaining> {
  double? _top;

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    // Where it would sit with the page scrolled to the top.
    final top =
        box.localToGlobal(Offset.zero).dy +
        (Scrollable.maybeOf(context)?.position.pixels ?? 0);
    if (_top == null || (top - _top!).abs() > 1) setState(() => _top = top);
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    final top = _top;
    final height = top == null
        ? 0.0
        : MediaQuery.sizeOf(context).height -
              top -
              MediaQuery.paddingOf(context).bottom;
    return ConstrainedBox(
      // A short screen or large text simply grows and scrolls.
      constraints: BoxConstraints(minHeight: height > 0 ? height : 0),
      child: Align(alignment: const Alignment(0, -0.33), child: widget.child),
    );
  }
}
