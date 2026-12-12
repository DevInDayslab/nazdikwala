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
    this.imageUrl,
  });

  final int itemCount;
  final String priceLabel;
  final VoidCallback onTap;

  /// Picture of the latest item, when it has one.
  final String? imageUrl;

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
              imageUrl: imageUrl,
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
    this.imageUrl,
  });

  final int itemCount;
  final String priceLabel;
  final VoidCallback onTap;
  final String? imageUrl;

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
    final picture = r.rw(40);

    return Center(
      heightFactor: 1,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: r.rw(6)),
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
                padding: EdgeInsets.all(r.rw(6)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipOval(
                      child: widget.imageUrl == null
                          ? Container(
                              width: picture,
                              height: picture,
                              color: Colors.white,
                              child: Icon(
                                LucideIcons.shoppingBag,
                                size: r.sp(20),
                                color: AppColors.navy,
                              ),
                            )
                          : HomeCardImage(
                              width: picture,
                              height: picture,
                              imageColor: AppColors.tile,
                              placeholderIcon: LucideIcons.shoppingBag,
                              imageUrl: widget.imageUrl,
                              borderRadius: BorderRadius.zero,
                            ),
                    ),
                    HGapPx(10),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'View cart',
                          style: AppText.title(context, color: Colors.white),
                        ),
                        Text(
                          '$items • ${widget.priceLabel}',
                          style: AppText.caption(
                            context,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    HGapPx(12),
                    CircleAvatar(
                      radius: r.rw(16),
                      backgroundColor: AppColors.brandOrange,
                      child: Icon(
                        LucideIcons.chevronRight,
                        size: r.sp(18),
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
