import 'package:flutter/material.dart';

import '../../../../core/theme/app_responsive.dart';

class HomeCardImage extends StatelessWidget {
  const HomeCardImage({
    super.key,
    required this.width,
    required this.height,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
    this.badge,
    this.borderRadius,
  });

  final double width;
  final double height;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final Widget? badge;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = borderRadius ?? BorderRadius.circular(r.radiusMd);

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          ClipRRect(
            borderRadius: radius,
            child: imageUrl != null
                ? Image.network(
                    imageUrl!,
                    width: width,
                    height: height,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => _Placeholder(
                      color: imageColor,
                      icon: placeholderIcon,
                    ),
                  )
                : _Placeholder(
                    color: imageColor,
                    icon: placeholderIcon,
                  ),
          ),
          if (badge != null)
            Positioned(
              top: r.rh(6),
              left: r.rw(6),
              child: badge!,
            ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.color,
    required this.icon,
  });

  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: color,
      child: Icon(
        icon,
        size: r.sp(28),
        color: Colors.white.withValues(alpha: 0.85),
      ),
    );
  }
}
