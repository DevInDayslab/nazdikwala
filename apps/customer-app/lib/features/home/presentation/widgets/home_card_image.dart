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
            child: _buildImage(),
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

  Widget _buildImage() {
    final url = imageUrl;
    if (url == null || url.isEmpty) {
      return _Placeholder(
        color: imageColor,
        icon: placeholderIcon,
        width: width,
        height: height,
      );
    }

    Widget errorBuilder(
      BuildContext context,
      Object error,
      StackTrace? stackTrace,
    ) {
      return _Placeholder(
        color: imageColor,
        icon: placeholderIcon,
        width: width,
        height: height,
      );
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: errorBuilder,
      );
    }

    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: errorBuilder,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.color,
    required this.icon,
    required this.width,
    required this.height,
  });

  final Color color;
  final IconData icon;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final side = width < height ? width : height;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: color,
      child: Icon(
        icon,
        size: side * 0.42,
        color: Colors.white.withValues(alpha: 0.85),
      ),
    );
  }
}
