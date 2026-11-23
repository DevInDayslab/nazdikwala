import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_url_resolver.dart';
import '../../../core/widgets/resolved_shop_image.dart';
import '../domain/catalog_item_initials.dart';

/// Catalogue thumbnail or hero image with initials + gradient when no photo.
class CatalogProductImage extends ConsumerWidget {
  const CatalogProductImage({
    super.key,
    required this.name,
    required this.size,
    required this.radius,
    this.imageUrl,
  });

  final String name;
  final double size;
  final double radius;
  final String? imageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: hasImage
            ? _CatalogPhoto(source: url, width: size, height: size, name: name)
            : _CatalogInitialsFallback(
                name: name,
                width: size,
                height: size,
              ),
      ),
    );
  }
}

class CatalogProductImageFill extends ConsumerWidget {
  const CatalogProductImageFill({
    super.key,
    required this.name,
    required this.imageUrl,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String name;
  final String? imageUrl;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = imageUrl?.trim();
    final hasImage = url != null && url.isNotEmpty;

    Widget child;
    if (hasImage) {
      child = _CatalogPhoto(
        source: url,
        name: name,
        fit: fit,
      );
    } else {
      child = _CatalogInitialsFallback(name: name, fontScale: 0.22);
    }

    if (borderRadius == null) return child;
    return ClipRRect(borderRadius: borderRadius!, child: child);
  }
}

class _CatalogInitialsFallback extends StatelessWidget {
  const _CatalogInitialsFallback({
    required this.name,
    this.width,
    this.height,
    this.fontScale = 0.32,
  });

  final String name;
  final double? width;
  final double? height;
  final double fontScale;

  @override
  Widget build(BuildContext context) {
    final side = width ?? height ?? 56;
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(gradient: catalogItemGradient(name)),
      child: Text(
        catalogItemInitials(name),
        style: GoogleFonts.inter(
          fontSize: side * fontScale,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          height: 1,
        ),
      ),
    );
  }
}

class _CatalogPhoto extends ConsumerWidget {
  const _CatalogPhoto({
    required this.source,
    required this.name,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  final String source;
  final String name;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fallback = _CatalogInitialsFallback(
      name: name,
      width: width,
      height: height,
      fontScale: 0.28,
    );

    if (source.startsWith('assets/')) {
      return Image.asset(
        source,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final file = File(source);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    final resolved = ApiUrlResolver.resolve(source);
    if (resolved != null && resolved.startsWith('http')) {
      if (resolved.contains('/v1/media/')) {
        return SizedBox(
          width: width,
          height: height,
          child: ResolvedShopImage(
            source: source,
            fit: fit,
            fallback: fallback,
          ),
        );
      }
      final cache = width != null
          ? (width! * View.of(context).devicePixelRatio).round().clamp(1, 4096)
          : null;
      return CachedNetworkImage(
        imageUrl: resolved,
        width: width,
        height: height,
        fit: fit,
        memCacheWidth: cache,
        memCacheHeight: cache,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (_, _) => fallback,
        errorWidget: (_, _, _) => fallback,
      );
    }

    return fallback;
  }
}
