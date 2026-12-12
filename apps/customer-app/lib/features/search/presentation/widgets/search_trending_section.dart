import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/search_models.dart';
import 'search_section_header.dart';

class SearchTrendingSection extends StatelessWidget {
  const SearchTrendingSection({super.key, required this.tags, this.onSelect});

  final List<SearchTrendingTag> tags;
  final ValueChanged<SearchTrendingTag>? onSelect;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) {
      return const SizedBox.shrink();
    }

    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SearchSectionHeader(title: 'Trending'),
        VGapPx(12),
        Padding(
          padding: r.screenPadding.copyWith(top: 0, bottom: 0),
          child: Wrap(
            spacing: r.rw(16),
            runSpacing: r.rh(10),
            children: [
              for (final tag in tags)
                GestureDetector(
                  onTap: () => onSelect?.call(tag),
                  child: Text(
                    tag.label,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.homeNavActive,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
