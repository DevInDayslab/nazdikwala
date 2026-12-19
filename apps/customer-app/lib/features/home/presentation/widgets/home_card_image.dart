import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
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
    this.fit = BoxFit.cover,
    this.fallback,
  });

  final double width;
  final double height;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final Widget? badge;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  /// Shown when the picture cannot be loaded, in place of the icon box.
  final Widget? fallback;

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
          ClipRRect(borderRadius: radius, child: _buildImage(context)),
          if (badge != null)
            Positioned(top: r.rh(6), left: r.rw(6), child: badge!),
        ],
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    Widget placeholder() {
      return fallback ??
          _Placeholder(icon: placeholderIcon, width: width, height: height);
    }

    final raw = imageUrl?.trim();
    if (raw != null && raw.startsWith('file://')) {
      final file = File.fromUri(Uri.parse(raw));
      if (file.existsSync()) {
        final pixelRatio = View.of(context).devicePixelRatio;
        return Image.file(
          file,
          width: width,
          height: height,
          fit: fit,
          cacheWidth: decodeSize(width, height, pixelRatio).width,
          cacheHeight: decodeSize(width, height, pixelRatio).height,
          errorBuilder: (context, error, stackTrace) => placeholder(),
        );
      }
    }

    final url = ApiUrlResolver.resolve(imageUrl);
    if (url == null || url.isEmpty) {
      return placeholder();
    }

    if (url.startsWith('assets/')) {
      return Image.asset(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    final pixelRatio = View.of(context).devicePixelRatio;
    final decode = decodeSize(width, height, pixelRatio);
    final source =
        ApiUrlResolver.sized(imageUrl, decode.width ?? decode.height) ?? url;

    if (_inWidgetTest) {
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: decode.width,
        cacheHeight: decode.height,
        errorBuilder: (context, error, stackTrace) => placeholder(),
      );
    }

    return CachedNetworkImage(
      imageUrl: source,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: decode.width,
      memCacheHeight: decode.height,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) => placeholder(),
      errorWidget: (context, url, error) => placeholder(),
    );
  }
}

bool get _inWidgetTest => WidgetsBinding.instance.runtimeType
    .toString()
    .contains('TestWidgetsFlutterBinding');

int? cachePx(double logical, double pixelRatio) {
  if (!logical.isFinite || logical <= 0) return null;
  return (logical * pixelRatio).round().clamp(1, 4096);
}

/// The size to decode an image at: its longer side only. Asking for both
/// resizes the picture to exactly that shape, which stretches it.
({int? width, int? height}) decodeSize(
  double width,
  double height,
  double pixelRatio,
) => width >= height
    ? (width: cachePx(width, pixelRatio), height: null)
    : (width: null, height: cachePx(height, pixelRatio));

Widget cachedRemoteImage({
  required BuildContext context,
  required String url,
  required double width,
  required double height,
  BoxFit fit = BoxFit.cover,
  Widget? error,
}) {
  final resolved = ApiUrlResolver.resolve(url) ?? url;
  final pixelRatio = View.of(context).devicePixelRatio;
  final decode = decodeSize(width, height, pixelRatio);
  final source =
      ApiUrlResolver.sized(url, decode.width ?? decode.height) ?? resolved;
  if (_inWidgetTest) {
    return Image.network(
      resolved,
      width: width,
      height: height,
      fit: fit,
      cacheWidth: decode.width,
      cacheHeight: decode.height,
      errorBuilder: (context, err, stackTrace) =>
          error ?? const SizedBox.shrink(),
    );
  }
  return CachedNetworkImage(
    imageUrl: source,
    width: width,
    height: height,
    fit: fit,
    memCacheWidth: decode.width,
    memCacheHeight: decode.height,
    fadeInDuration: Duration.zero,
    fadeOutDuration: Duration.zero,
    errorWidget: (context, url, err) => error ?? const SizedBox.shrink(),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.icon,
    required this.width,
    required this.height,
  });

  final IconData icon;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final side = width < height ? width : height;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: AppColors.tile,
      child: Icon(icon, size: side * 0.36, color: AppColors.textMuted),
    );
  }
}
