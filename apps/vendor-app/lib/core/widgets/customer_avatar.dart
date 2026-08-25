import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../network/api_url_resolver.dart';
import '../theme/app_colors.dart';
import 'resolved_shop_image.dart';

/// Circular customer profile photo with initials fallback.
class CustomerAvatar extends ConsumerWidget {
  const CustomerAvatar({
    super.key,
    required this.size,
    required this.initials,
    this.photoUrl,
    this.backgroundColor = AppColors.vendorDark,
    this.initialsColor = Colors.white,
    this.fontSize,
  });

  final double size;
  final String initials;
  final String? photoUrl;
  final Color backgroundColor;
  final Color initialsColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final url = photoUrl?.trim();
    final hasUrl = url != null && url.isNotEmpty;
    final fallback = _InitialsFallback(
      size: size,
      initials: initials,
      backgroundColor: backgroundColor,
      initialsColor: initialsColor,
      fontSize: fontSize,
    );

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: hasUrl
            ? Stack(
                fit: StackFit.expand,
                children: [
                  fallback,
                  _CustomerPhoto(
                    path: url,
                    size: size,
                  ),
                ],
              )
            : fallback,
      ),
    );
  }
}

class _CustomerPhoto extends StatelessWidget {
  const _CustomerPhoto({
    required this.path,
    required this.size,
  });

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    final file = File(path);
    if (file.existsSync()) {
      return Image.file(
        file,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
    }

    final resolved = ApiUrlResolver.resolve(path);
    if (resolved == null) return const SizedBox.shrink();

    return ResolvedShopImage(
      source: resolved,
      fit: BoxFit.cover,
      fallback: const SizedBox.shrink(),
    );
  }
}

class _InitialsFallback extends StatelessWidget {
  const _InitialsFallback({
    required this.size,
    required this.initials,
    required this.backgroundColor,
    required this.initialsColor,
    this.fontSize,
  });

  final double size;
  final String initials;
  final Color backgroundColor;
  final Color initialsColor;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: backgroundColor,
      child: Text(
        initials,
        style: GoogleFonts.inter(
          fontSize: fontSize ?? size * 0.32,
          fontWeight: FontWeight.w700,
          color: initialsColor,
          height: 1,
        ),
      ),
    );
  }
}
