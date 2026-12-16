import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../data/stories.dart';

/// Text on a story, laid out on a 9:16 stage centred in the screen, which is
/// the same stage the vendor placed it on.
class StoryOverlayLayer extends StatelessWidget {
  const StoryOverlayLayer({super.key, required this.overlays});

  final List<StoryOverlay> overlays;

  @override
  Widget build(BuildContext context) {
    if (overlays.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) {
          var w = box.maxWidth;
          var h = w * 16 / 9;
          if (h > box.maxHeight) {
            h = box.maxHeight;
            w = h * 9 / 16;
          }
          return Center(
            child: SizedBox(
              width: w,
              height: h,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final item in overlays)
                    Positioned(
                      left: item.x * w,
                      top: item.y * h,
                      child: FractionalTranslation(
                        translation: const Offset(-0.5, -0.5),
                        child: Transform.rotate(
                          angle: item.rotation,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: w * 0.9),
                            child: Text(
                              item.text,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: w * 0.075 * item.scale,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                color: item.color,
                                shadows: const [
                                  Shadow(
                                    blurRadius: 6,
                                    color: Color(0x99000000),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
