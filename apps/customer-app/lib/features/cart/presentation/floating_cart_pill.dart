import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../home/presentation/widgets/home_card_image.dart';

/// Compact cart button that floats above the tab bar while the cart has
/// items. Slides in when the first item is added and pops on every change.
class FloatingCartPill extends StatelessWidget {
  const FloatingCartPill({
    super.key,
    required this.itemCount,
    required this.priceLabel,
    required this.onTap,
    this.imageUrls = const [],
  });

  final int itemCount;
  final String priceLabel;
  final VoidCallback onTap;

  /// One entry per product in the cart, newest last; null when it has no
  /// photo. The last three are shown.
  final List<String?> imageUrls;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 320),
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        alignment: Alignment.topCenter,
        child: SlideTransition(
          // The overshoot is on the slide only: sizes cannot exceed 1.
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: child,
        ),
      ),
      child: itemCount > 0
          ? _Pill(
              itemCount: itemCount,
              priceLabel: priceLabel,
              imageUrls: imageUrls,
              onTap: onTap,
            )
          : const SizedBox(width: double.infinity),
    );
  }
}

class _Pill extends StatefulWidget {
  const _Pill({
    required this.itemCount,
    required this.priceLabel,
    required this.onTap,
    required this.imageUrls,
  });

  final int itemCount;
  final String priceLabel;
  final VoidCallback onTap;
  final List<String?> imageUrls;

  @override
  State<_Pill> createState() => _PillState();
}

class _PillState extends State<_Pill> with SingleTickerProviderStateMixin {
  late final AnimationController _bump;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _bump = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1, end: 1.08), weight: 1),
      TweenSequenceItem(tween: Tween(begin: 1.08, end: 1), weight: 1),
    ]).animate(_bump);
  }

  @override
  void didUpdateWidget(covariant _Pill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemCount != widget.itemCount) _bump.forward(from: 0);
  }

  @override
  void dispose() {
    _bump.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final items =
        '${widget.itemCount} ${widget.itemCount == 1 ? 'item' : 'items'}';
    final picture = r.rw(34);

    return Center(
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rw(5)),
        child: ScaleTransition(
          scale: _scale,
          child: Material(
            key: const Key('view-cart-bar'),
            color: AppColors.navy,
            shape: const StadiumBorder(),
            elevation: 6,
            shadowColor: AppColors.navy.withValues(alpha: 0.5),
            child: InkWell(
              onTap: widget.onTap,
              customBorder: const StadiumBorder(),
              child: Padding(
                padding: EdgeInsets.all(r.rw(5)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _Thumbs(imageUrls: widget.imageUrls, size: picture),
                    HGapPx(10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'View cart',
                          style: AppText.label(context, color: Colors.white),
                        ),
                        Text(
                          '$items • ${widget.priceLabel}',
                          style: AppText.caption(
                            context,
                            color: Colors.white70,
                          ).copyWith(fontSize: r.sp(11)),
                        ),
                      ],
                    ),
                    HGapPx(12),
                    CircleAvatar(
                      radius: r.rw(14),
                      backgroundColor: AppColors.brandOrange,
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: r.sp(16),
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Overlapping product pictures, the newest on the right and on top.
class _Thumbs extends StatelessWidget {
  const _Thumbs({required this.imageUrls, required this.size});

  final List<String?> imageUrls;
  final double size;

  @override
  Widget build(BuildContext context) {
    final urls = imageUrls.isEmpty
        ? const <String?>[null]
        : imageUrls.sublist(math.max(0, imageUrls.length - 3));
    final step = size * 0.55;

    return SizedBox(
      width: size + step * (urls.length - 1),
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < urls.length; i++)
            Positioned(
              key: ValueKey('cart-thumb-$i'),
              left: step * i,
              child: _Thumb(url: urls[i], size: size),
            ),
        ],
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({required this.url, required this.size});

  final String? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final art = size * 0.68;
    final parcel = Center(
      child: Image.asset(
        'assets/images/home/icons3d/parcel-box.png',
        width: art,
        height: art,
        cacheWidth: cachePx(art, MediaQuery.devicePixelRatioOf(context)),
      ),
    );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      // The ring separates neighbouring pictures.
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.navy, width: 2),
      ),
      child: url == null
          ? parcel
          : HomeCardImage(
              width: size,
              height: size,
              imageColor: AppColors.tile,
              placeholderIcon: LucideIcons.shoppingBag,
              imageUrl: url,
              borderRadius: BorderRadius.zero,
            ),
    );
  }
}
