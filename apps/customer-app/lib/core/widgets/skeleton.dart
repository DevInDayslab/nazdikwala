import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_responsive.dart';
import 'app_back_button.dart';
import 'app_loader.dart';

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

/// Loading body for inbox / search / hub screens. Chrome stays outside.
class SkeletonListBody extends StatelessWidget {
  const SkeletonListBody({super.key});

  @override
  Widget build(BuildContext context) =>
      const AppLoader(key: Key('skeleton-list'));
}

/// Back button and loader while a detail screen's first fetch is in flight.
class SkeletonDetailChrome extends StatelessWidget {
  const SkeletonDetailChrome({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: Stack(
        children: [
          const AppLoader(),
          SafeArea(
            child: Padding(
              padding: r.headerPadding(),
              child: AppBackButton(onPressed: onBack),
            ),
          ),
        ],
      ),
    );
  }
}

class SkeletonChatBody extends StatelessWidget {
  const SkeletonChatBody({super.key});

  @override
  Widget build(BuildContext context) => const AppLoader();
}
