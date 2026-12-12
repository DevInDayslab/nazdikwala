import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_models.dart';
import 'search_section_header.dart';

class SearchPopularSection extends StatelessWidget {
  const SearchPopularSection({
    super.key,
    required this.categories,
    this.onSelect,
  });

  final List<SearchPopularCategory> categories;
  final ValueChanged<SearchPopularCategory>? onSelect;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SearchSectionHeader(title: 'Popular'),
        VGapPx(12),
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: r.rw(10),
              mainAxisSpacing: r.rh(10),
              mainAxisExtent: r.rh(56),
            ),
            itemBuilder: (context, index) {
              final category = categories[index];
              return _PopularCard(
                category: category,
                onTap: () => onSelect?.call(category),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _PopularCard extends StatelessWidget {
  const _PopularCard({required this.category, this.onTap});

  final SearchPopularCategory category;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(16));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: radius,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: r.rw(14)),
            child: Row(
              children: [
                Container(
                  width: r.rw(32),
                  height: r.rw(32),
                  decoration: BoxDecoration(
                    color: category.iconBgColor,
                    borderRadius: BorderRadius.circular(r.rw(10)),
                  ),
                  child: Icon(
                    category.icon,
                    size: r.sp(16),
                    color: category.iconColor,
                  ),
                ),
                HGapPx(10),
                Expanded(
                  child: Text(
                    category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
