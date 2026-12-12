import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';
import 'app_back_button.dart';

class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: widget.child,
    );
  }
}

class SkeletonBar extends StatelessWidget {
  const SkeletonBar({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.radius = 6,
  });

  final double height;
  final double width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(height: height, width: width),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, required this.size, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? AppColors.border,
        shape: BoxShape.circle,
      ),
      child: SizedBox(width: size, height: size),
    );
  }
}

/// Pulsing list rows for inbox / search / hub screens. Chrome stays outside.
class SkeletonListBody extends StatelessWidget {
  const SkeletonListBody({
    super.key,
    this.itemCount = 6,
    this.showAvatar = true,
    this.shrinkWrap = false,
  });

  final int itemCount;
  final bool showAvatar;
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SkeletonPulse(
      child: ListView.separated(
        key: const Key('skeleton-list'),
        physics: const NeverScrollableScrollPhysics(),
        shrinkWrap: shrinkWrap,
        padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(8), r.rw(16), r.rh(24)),
        itemCount: itemCount,
        separatorBuilder: (_, _) => SizedBox(height: r.rh(10)),
        itemBuilder: (_, _) => Container(
          padding: EdgeInsets.all(r.rw(12)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              if (showAvatar) ...[
                SkeletonCircle(size: r.rw(44)),
                SizedBox(width: r.rw(12)),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBar(height: r.rh(14), width: r.rw(160), radius: 4),
                    SizedBox(height: r.rh(8)),
                    SkeletonBar(height: r.rh(11), radius: 4),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Hero + card chrome while a detail screen's first fetch is in flight.
class SkeletonDetailChrome extends StatelessWidget {
  const SkeletonDetailChrome({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SkeletonPulse(
        child: Column(
          children: [
            SizedBox(
              height: r.rh(268),
              width: double.infinity,
              child: Stack(
                children: [
                  const ColoredBox(
                    color: AppColors.background,
                    child: SizedBox.expand(),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: r.headerPadding(),
                      child: AppBackButton(onPressed: onBack),
                    ),
                  ),
                ],
              ),
            ),
            Transform.translate(
              offset: Offset(0, -r.rh(28)),
              child: Padding(
                padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), 0),
                child: Container(
                  height: r.rh(160),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(r.radiusXl),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(8), r.rw(16), 0),
              child: Column(
                children: [
                  SkeletonBar(height: r.rh(14), radius: 4),
                  SizedBox(height: r.rh(10)),
                  SkeletonBar(height: r.rh(14), width: r.rw(220), radius: 4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SkeletonChatBody extends StatelessWidget {
  const SkeletonChatBody({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SkeletonPulse(
      child: Padding(
        padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBar(
                height: r.rh(36),
                width: r.rw(180),
                radius: 12,
              ),
            ),
            SizedBox(height: r.rh(12)),
            Align(
              alignment: Alignment.centerRight,
              child: SkeletonBar(
                height: r.rh(36),
                width: r.rw(140),
                radius: 12,
              ),
            ),
            SizedBox(height: r.rh(12)),
            Align(
              alignment: Alignment.centerLeft,
              child: SkeletonBar(
                height: r.rh(48),
                width: r.rw(220),
                radius: 12,
              ),
            ),
            SizedBox(height: r.rh(12)),
            Align(
              alignment: Alignment.centerRight,
              child: SkeletonBar(
                height: r.rh(36),
                width: r.rw(100),
                radius: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
