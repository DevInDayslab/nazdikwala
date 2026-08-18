import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../cart/data/cart_formatters.dart';
import '../../data/food_models.dart';

class RestaurantCoverHeader extends StatelessWidget {
  const RestaurantCoverHeader({
    super.key,
    required this.imageUrl,
    required this.onBack,
  });

  final String imageUrl;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final height = r.rh(200);

    return Stack(
      children: [
        Image.network(
          imageUrl,
          width: double.infinity,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            width: double.infinity,
            height: height,
            color: AppColors.border,
          ),
        ),
        Positioned(
          top: r.rh(8),
          left: r.screenPadding.left,
          child: Material(
            color: Colors.black.withValues(alpha: 0.35),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onBack,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: EdgeInsets.all(r.rw(8)),
                child: Icon(
                  LucideIcons.arrowLeft,
                  size: r.iconMd,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RestaurantInfoHeader extends StatelessWidget {
  const RestaurantInfoHeader({
    super.key,
    required this.restaurant,
  });

  final RestaurantDetail restaurant;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(14), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            restaurant.name,
            style: GoogleFonts.inter(
              fontSize: r.sp(22),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(6),
          Row(
            children: [
              const Icon(
                Icons.star_rounded,
                size: 16,
                color: Color(0xFFF59E0B),
              ),
              HGapPx(4),
              Text(
                '${restaurant.rating} (${restaurant.reviewCountLabel})',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
              _dot(r),
              Text(
                restaurant.cuisine,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              _dot(r),
              Text(
                restaurant.distance,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              _dot(r),
              Text(
                restaurant.isOpen ? '● Open' : '● Closed',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w600,
                  color: restaurant.isOpen
                      ? AppColors.success
                      : AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dot(AppResponsive r) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(6)),
      child: Text(
        '·',
        style: GoogleFonts.inter(
          fontSize: r.sp(13),
          color: AppColors.textMuted,
        ),
      ),
    );
  }
}

class MenuHighlightsRow extends StatelessWidget {
  const MenuHighlightsRow({
    super.key,
    required this.items,
  });

  final List<MenuHighlight> items;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(16), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Menu Highlights',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(12),
          Row(
            children: items.map((item) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: item == items.last ? 0 : r.rw(10),
                  ),
                  child: _MenuHighlightCard(item: item),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _MenuHighlightCard extends StatelessWidget {
  const _MenuHighlightCard({required this.item});

  final MenuHighlight item;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageHeight = r.rh(88);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(r.radiusMd),
          child: item.imageUrl != null
              ? Image.network(
                  item.imageUrl!,
                  width: double.infinity,
                  height: imageHeight,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: double.infinity,
                    height: imageHeight,
                    color: item.imageColor,
                  ),
                )
              : Container(
                  width: double.infinity,
                  height: imageHeight,
                  color: item.imageColor,
                ),
        ),
        VGapPx(8),
        Text(
          item.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        VGapPx(2),
        Text(
          CartFormatters.inr(item.price),
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}

class RestaurantBillEstimateCard extends StatelessWidget {
  const RestaurantBillEstimateCard({
    super.key,
    required this.foodTotal,
    required this.gstAmount,
    required this.serviceCharge,
  });

  final int foodTotal;
  final int gstAmount;
  final int serviceCharge;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: r.rh(16), bottom: 0),
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bill Estimate',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(12),
          _BillRow(
            label: 'Food total (approx.)',
            value: CartFormatters.inr(foodTotal),
          ),
          VGapPx(8),
          _BillRow(
            label: 'GST (5%)',
            value: CartFormatters.inr(gstAmount),
          ),
          VGapPx(8),
          _BillRow(
            label: 'Service Charge',
            value: serviceCharge == 0
                ? '₹0 · Not applicable'
                : CartFormatters.inr(serviceCharge),
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class RestaurantOptionSection extends StatelessWidget {
  const RestaurantOptionSection({
    super.key,
    required this.icon,
    required this.title,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.suffixBuilder,
  });

  final IconData icon;
  final String title;
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelected;
  final String Function(String option)? suffixBuilder;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(16), bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: r.sp(16), color: AppColors.textSecondary),
              HGapPx(8),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          VGapPx(12),
          Row(
            children: options.map((option) {
              final isSelected = option == selected;
              final label = suffixBuilder?.call(option) ?? option;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: option == options.last ? 0 : r.rw(8),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelected(option),
                      borderRadius: BorderRadius.circular(r.radiusMd),
                      child: Ink(
                        padding: EdgeInsets.symmetric(vertical: r.rh(12)),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.homeNavActive
                              : AppColors.surface,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.homeNavActive
                                : AppColors.border,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            label,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(13),
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class RestaurantBookTableBar extends StatelessWidget {
  const RestaurantBookTableBar({super.key, required this.onBook});

  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.screenPadding.left,
        r.rh(12),
        r.screenPadding.right,
        r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: FilledButton(
          onPressed: onBook,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.homeNavActive,
            foregroundColor: Colors.white,
            minimumSize: Size(double.infinity, r.rh(52)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
          ),
          child: Text(
            'Book Table',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
