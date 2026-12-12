import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/product_models.dart';

class ProductDetailAccordions extends StatefulWidget {
  const ProductDetailAccordions({super.key, required this.product});

  final ProductDetail product;

  @override
  State<ProductDetailAccordions> createState() =>
      _ProductDetailAccordionsState();
}

class _ProductDetailAccordionsState extends State<ProductDetailAccordions> {
  bool _highlightsOpen = true;
  bool _informationOpen = false;
  bool _showAllHighlights = false;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final product = widget.product;
    final highlights = product.highlights;
    final visible = _showAllHighlights || highlights.length <= 4
        ? highlights
        : highlights.take(4).toList();

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.screenPadding.left),
      child: Column(
        children: [
          if (highlights.isNotEmpty)
            _AccordionCard(
              title: 'Highlights',
              expanded: _highlightsOpen,
              onToggle: () =>
                  setState(() => _highlightsOpen = !_highlightsOpen),
              child: Column(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    _SpecRow(spec: visible[i]),
                    if (i < visible.length - 1)
                      Divider(
                        height: r.rh(18),
                        color: AppColors.border.withValues(alpha: 0.8),
                      ),
                  ],
                  if (highlights.length > 4) ...[
                    VGapPx(8),
                    GestureDetector(
                      onTap: () => setState(
                        () => _showAllHighlights = !_showAllHighlights,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _showAllHighlights ? 'View less' : 'View more',
                            style: GoogleFonts.figtree(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeNavActive,
                            ),
                          ),
                          HGapPx(4),
                          Icon(
                            _showAllHighlights
                                ? LucideIcons.chevronUp
                                : LucideIcons.chevronDown,
                            size: r.sp(16),
                            color: AppColors.homeNavActive,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (highlights.isNotEmpty) VGapPx(10),
          _AccordionCard(
            title: 'Information',
            expanded: _informationOpen,
            onToggle: () =>
                setState(() => _informationOpen = !_informationOpen),
            child: Text(
              product.information ??
                  '${product.name} is available from ${product.seller.name}.',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccordionCard extends StatelessWidget {
  const _AccordionCard({
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(r.radiusLg),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: r.rw(16),
                vertical: r.rh(14),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      textAlign: expanded ? TextAlign.start : TextAlign.center,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w800,
                        color: AppColors.homeNavy,
                      ),
                    ),
                  ),
                  Icon(
                    expanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: r.sp(18),
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          if (expanded)
            Padding(
              padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(16)),
              child: child,
            ),
        ],
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.spec});

  final ProductSpec spec;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: r.rw(120),
          child: Text(
            spec.label,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
        ),
        Expanded(
          child: Text(
            spec.value,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
