import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../data/orders_models.dart';

class RateOrderHeader extends StatelessWidget {
  const RateOrderHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.homePadding.left,
        r.rh(8),
        r.screenPadding.right,
        r.rh(8),
      ),
      child: Row(
        children: [
          _RateOrderBackButton(onTap: onBack),
          HGapPx(8),
          Text(
            'Rate Your Order',
            style: GoogleFonts.inter(
              fontSize: r.sp(20),
              fontWeight: FontWeight.w800,
              color: AppColors.homeNavy,
            ),
          ),
        ],
      ),
    );
  }
}

class _RateOrderBackButton extends StatelessWidget {
  const _RateOrderBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: r.rw(38),
          height: r.rw(38),
          decoration: BoxDecoration(
            color: AppColors.surface,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: r.rw(6),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Icon(
            LucideIcons.arrowLeft,
            size: r.iconSm,
            color: AppColors.homeNavActive,
          ),
        ),
      ),
    );
  }
}

class RateOrderProductCard extends StatelessWidget {
  const RateOrderProductCard({
    super.key,
    required this.order,
    required this.rating,
    required this.onRatingChanged,
  });

  final OrderReviewInfo order;
  final int rating;
  final ValueChanged<int> onRatingChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final imageSize = r.rw(72);

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
      padding: EdgeInsets.all(r.rw(20)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(
        children: [
          HomeCardImage(
            width: imageSize,
            height: imageSize,
            imageColor: order.imageColor,
            placeholderIcon: order.placeholderIcon,
            imageUrl: order.imageUrl,
            borderRadius: BorderRadius.circular(r.radiusMd),
          ),
          VGapPx(14),
          Text(
            order.productName,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(6),
          Text(
            '${order.sellerName} · ${order.deliveredLabel}',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final starIndex = index + 1;
              final filled = starIndex <= rating;
              return GestureDetector(
                onTap: () => onRatingChanged(starIndex),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: r.sp(30),
                    color: filled
                        ? const Color(0xFFF59E0B)
                        : AppColors.border,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class RateOrderCommentCard extends StatelessWidget {
  const RateOrderCommentCard({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.screenPadding.copyWith(top: 0, bottom: 0),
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
            'Add a comment (optional)',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          TextField(
            controller: controller,
            maxLines: 4,
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Great product, quick pickup and fair pricing...',
              hintStyle: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.homeBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: const BorderSide(color: AppColors.homeNavActive),
              ),
              contentPadding: EdgeInsets.all(r.rw(12)),
            ),
          ),
        ],
      ),
    );
  }
}

class RateOrderProblemSection extends StatelessWidget {
  const RateOrderProblemSection({
    super.key,
    required this.onReportFraud,
    required this.onReportFakeListing,
  });

  final VoidCallback onReportFraud;
  final VoidCallback onReportFakeListing;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: AppColors.border.withValues(alpha: 0.9)),
          VGapPx(16),
          Text(
            'Having a problem instead?',
            style: GoogleFonts.inter(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(4),
          Text(
            'Report this seller if something felt wrong',
            style: GoogleFonts.inter(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(12),
          Wrap(
            spacing: r.rw(10),
            runSpacing: r.rh(8),
            children: [
              _ReportChip(
                label: 'Fraud',
                icon: LucideIcons.triangleAlert,
                onTap: onReportFraud,
              ),
              _ReportChip(
                label: 'Fake Listing',
                icon: LucideIcons.circleX,
                onTap: onReportFakeListing,
              ),
            ],
          ),
          VGapPx(16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                LucideIcons.info,
                size: r.sp(12),
                color: AppColors.textMuted,
              ),
              HGapPx(6),
              Flexible(
                child: Text(
                  'Reports are reviewed by our trust & safety team',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportChip extends StatelessWidget {
  const _ReportChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.errorBg,
      borderRadius: BorderRadius.circular(r.rw(999)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(999)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(12),
            vertical: r.rh(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: r.sp(14), color: AppColors.error),
              HGapPx(6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RateOrderSubmitBar extends StatelessWidget {
  const RateOrderSubmitBar({
    super.key,
    required this.onSubmit,
  });

  final VoidCallback onSubmit;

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
          onPressed: onSubmit,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.homeNavActive,
            foregroundColor: Colors.white,
            minimumSize: Size(double.infinity, r.rh(52)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
          ),
          child: Text(
            'Submit Review',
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
