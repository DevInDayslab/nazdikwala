import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../search/data/search_models.dart';
import 'home_card_image.dart';

class HomeSearchResultsWindow extends StatelessWidget {
  const HomeSearchResultsWindow({
    super.key,
    required this.query,
    required this.results,
    this.isLoading = false,
    this.errorMessage,
    this.onClose,
    this.onResultTap,
  });

  final String query;
  final List<SearchResultItem> results;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onClose;
  final ValueChanged<SearchResultItem>? onResultTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.42;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(18)),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: r.rw(22),
              offset: Offset(0, r.rh(8)),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(14),
                r.rh(12),
                r.rw(6),
                r.rh(8),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      results.isEmpty
                          ? 'No matches'
                          : '${results.length} result${results.length == 1 ? '' : 's'}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      LucideIcons.x,
                      size: r.sp(16),
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: AppColors.border.withValues(alpha: 0.8)),
            if (isLoading)
              Padding(
                padding: EdgeInsets.all(r.rh(24)),
                child: const Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(18),
                  r.rw(16),
                  r.rh(22),
                ),
                child: Text(
                  errorMessage!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.error,
                  ),
                ),
              )
            else if (results.isEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(16),
                  r.rh(18),
                  r.rw(16),
                  r.rh(22),
                ),
                child: Text(
                  'No matches for "$query"',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.symmetric(vertical: r.rh(6)),
                  itemCount: results.length,
                  separatorBuilder: (_, _) => Divider(
                    height: 1,
                    indent: r.rw(70),
                    color: AppColors.border.withValues(alpha: 0.7),
                  ),
                  itemBuilder: (context, index) {
                    final item = results[index];
                    return _ResultRow(
                      item: item,
                      onTap: () => onResultTap?.call(item),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.item, this.onTap});

  final SearchResultItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(44);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: r.rw(12), vertical: r.rh(8)),
        child: Row(
          children: [
            HomeCardImage(
              width: imageSize,
              height: imageSize,
              imageColor: item.imageColor,
              placeholderIcon: item.placeholderIcon,
              imageUrl: item.imageUrl,
              borderRadius: BorderRadius.circular(r.radiusSm),
            ),
            HGapPx(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    '${item.sellerName} · ${item.distance}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            HGapPx(8),
            Text(
              item.price,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
