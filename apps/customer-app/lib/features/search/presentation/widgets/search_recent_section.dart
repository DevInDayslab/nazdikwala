import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import 'search_section_header.dart';

class SearchRecentSection extends StatelessWidget {
  const SearchRecentSection({
    super.key,
    required this.searches,
    this.onClearAll,
    this.onRemove,
    this.onSelect,
  });

  final List<String> searches;
  final VoidCallback? onClearAll;
  final ValueChanged<String>? onRemove;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    if (searches.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchSectionHeader(
          title: 'Recent',
          actionLabel: 'Clear all',
          onAction: onClearAll,
        ),
        VGapPx(8),
        ...searches.map(
          (query) => _RecentRow(
            query: query,
            onSelect: () => onSelect?.call(query),
            onRemove: () => onRemove?.call(query),
          ),
        ),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.query, this.onSelect, this.onRemove});

  final String query;
  final VoidCallback? onSelect;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onSelect,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.screenPadding.left,
            vertical: r.rh(10),
          ),
          child: Row(
            children: [
              Icon(
                LucideIcons.clock,
                size: r.sp(16),
                color: AppColors.textMuted,
              ),
              HGapPx(12),
              Expanded(
                child: Text(
                  query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onRemove,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: EdgeInsets.all(r.rw(4)),
                  child: Icon(
                    LucideIcons.x,
                    size: r.sp(14),
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
