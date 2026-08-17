import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';

class HomeCategoryItem {
  const HomeCategoryItem({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.iconBgColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Color iconBgColor;
  final VoidCallback? onTap;
}

class HomeCategoryRow extends StatelessWidget {
  const HomeCategoryRow({
    super.key,
    required this.items,
  });

  final List<HomeCategoryItem> items;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final itemSize = r.rw(58);

    return SizedBox(
      height: itemSize + r.rh(30),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: r.screenPadding.copyWith(top: 0, bottom: 0),
        itemCount: items.length,
        separatorBuilder: (_, _) => HGapPx(14),
        itemBuilder: (context, index) {
          final item = items[index];
          return _CategoryCircle(
            item: item,
            size: itemSize,
          );
        },
      ),
    );
  }
}

class _CategoryCircle extends StatelessWidget {
  const _CategoryCircle({
    required this.item,
    required this.size,
  });

  final HomeCategoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(size / 2),
        child: SizedBox(
          width: size + r.rw(2),
          child: Column(
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      item.iconBgColor,
                      item.iconBgColor.withValues(alpha: 0.65),
                    ],
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: item.iconColor.withValues(alpha: 0.18),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: item.iconColor.withValues(alpha: 0.12),
                      blurRadius: r.rw(10),
                      offset: Offset(0, r.rh(4)),
                    ),
                  ],
                ),
                child: Icon(
                  item.icon,
                  size: r.sp(24),
                  color: item.iconColor,
                ),
              ),
              VGapPx(8),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: r.sp(11),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
