import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'banner_design.dart';

/// The banner as customers meet it: under the Home header and search bar, with
/// the same colour carried up and the app's own "Sponsored" chip.
class BannerAppPreview extends StatelessWidget {
  const BannerAppPreview({
    super.key,
    required this.color,
    required this.banner,
    this.showHeader = true,
  });

  final Color color;

  /// Drawn at [bannerSize].
  final Widget banner;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final head = Color.lerp(color, Colors.black, 0.5)!;
    Text label(String value, double size, Color color, [FontWeight? weight]) =>
        Text(
          value,
          maxLines: 1,
          style: GoogleFonts.figtree(
            fontSize: size,
            color: color,
            fontWeight: weight ?? FontWeight.w700,
          ),
        );

    // A picture of another screen: scaled as one piece, whatever the text size.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Semantics(
        label: 'Preview of your banner in the customer app',
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: FittedBox(
            child: SizedBox(
              width: bannerSize.width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showHeader)
                    Container(
                      color: head,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label('Your area', 15, Colors.white),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final (i, tab) in const [
                                'Nearby Deals',
                                'Top Rated',
                                'Buy / Sell',
                              ].indexed)
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.only(right: 4),
                                    padding: const EdgeInsets.fromLTRB(
                                      0,
                                      12,
                                      0,
                                      8,
                                    ),
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: i == 0
                                          ? color
                                          : Colors.white.withValues(
                                              alpha: 0.08,
                                            ),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                    ),
                                    child: label(tab, 11, Colors.white),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  Container(
                    color: color,
                    padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: label(
                        'Search products, shops, places',
                        12,
                        Colors.black45,
                        FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox.fromSize(
                    size: bannerSize,
                    child: Stack(
                      children: [
                        Positioned.fill(child: banner),
                        Positioned(
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: label('Sponsored', 9, Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A finished banner picture, from this phone or the server.
class BannerPicture extends StatelessWidget {
  const BannerPicture({super.key, required this.source});

  final String source;

  @override
  Widget build(BuildContext context) => source.startsWith('http')
      ? CachedNetworkImage(imageUrl: source, fit: BoxFit.cover)
      : Image.file(File(source), fit: BoxFit.cover);
}
