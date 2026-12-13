import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../home/presentation/widgets/home_card_image.dart';
import '../../application/orders_provider.dart';
import '../../data/orders_models.dart';

class RateOrderHeader extends StatelessWidget {
  const RateOrderHeader({super.key, required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.headerPadding(bottom: 8),
      child: Row(
        children: [
          _RateOrderBackButton(onTap: onBack),
          SizedBox(width: r.headerBackGap),
          Text(
            'Rate Your Order',
            style: GoogleFonts.figtree(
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
            CupertinoIcons.back,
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
      margin: r.homePadding.copyWith(top: 0, bottom: 0),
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
            style: GoogleFonts.figtree(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(6),
          Text(
            '${order.sellerName} · ${order.deliveredLabel}',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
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
                    color: filled ? const Color(0xFFF59E0B) : AppColors.border,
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
  const RateOrderCommentCard({super.key, required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: r.homePadding.copyWith(top: 0, bottom: 0),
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
            style: GoogleFonts.figtree(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          TextField(
            controller: controller,
            maxLines: 4,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Great product, quick pickup and fair pricing...',
              hintStyle: GoogleFonts.figtree(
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
      padding: r.homePadding.copyWith(top: 0, bottom: 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(color: AppColors.border.withValues(alpha: 0.9)),
          VGapPx(16),
          Text(
            'Having a problem instead?',
            style: GoogleFonts.figtree(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(4),
          Text(
            'Report this seller if something felt wrong',
            style: GoogleFonts.figtree(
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
                  style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
  const RateOrderSubmitBar({super.key, required this.onSubmit});

  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(
        r.homePadding.left,
        r.rh(12),
        r.homePadding.right,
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
            style: GoogleFonts.figtree(
              fontSize: r.sp(15),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showRateOrderSheet(
  BuildContext context, {
  required String orderId,
  required String storeName,
}) {
  final r = context.r;
  return showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: EdgeInsets.symmetric(horizontal: r.rw(24), vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.rw(20)),
      ),
      child: SingleChildScrollView(
        child: RateOrderSheet(orderId: orderId, storeName: storeName),
      ),
    ),
  );
}

class RateOrderSheet extends ConsumerStatefulWidget {
  const RateOrderSheet({
    super.key,
    required this.orderId,
    required this.storeName,
  });

  final String orderId;
  final String storeName;

  @override
  ConsumerState<RateOrderSheet> createState() => _RateOrderSheetState();
}

class _RateOrderSheetState extends ConsumerState<RateOrderSheet> {
  int? _rating;
  bool _submitting = false;
  late final TextEditingController _commentController;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final rating = _rating;
    if (rating == null || _submitting) return;

    setState(() => _submitting = true);
    final messenger = ScaffoldMessenger.of(context);
    await ref
        .read(ordersProvider.notifier)
        .submitReview(
          widget.orderId,
          rating: rating,
          comment: _commentController.text,
        );
    if (!mounted) return;
    Navigator.of(context).pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Thank you for your review'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      key: const Key('rate-order-sheet'),
      padding: EdgeInsets.fromLTRB(r.rw(20), r.rh(20), r.rw(20), r.rh(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _RatedOrderSummary(
            orderId: widget.orderId,
            title: Text(
              'Rate ${widget.storeName}',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.homeNavy,
              ),
            ),
          ),
          VGapPx(6),
          Text(
            'Tap a star and send your review',
            textAlign: TextAlign.center,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          VGapPx(16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final star = index + 1;
              final filled = _rating != null && star <= _rating!;
              return GestureDetector(
                key: Key('rate-order-sheet-star-$star'),
                onTap: _submitting
                    ? null
                    : () => setState(() => _rating = star),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
                  child: Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: r.sp(34),
                    color: filled ? const Color(0xFFF59E0B) : AppColors.border,
                  ),
                ),
              );
            }),
          ),
          VGapPx(16),
          TextField(
            key: const Key('rate-order-sheet-comment'),
            controller: _commentController,
            enabled: !_submitting,
            maxLines: 3,
            style: GoogleFonts.figtree(
              fontSize: r.sp(13),
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
            decoration: InputDecoration(
              hintText: 'Write a comment (optional)',
              hintStyle: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
              filled: true,
              fillColor: AppColors.homeBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
                borderSide: const BorderSide(color: AppColors.homeNavActive),
              ),
              contentPadding: EdgeInsets.all(r.rw(12)),
            ),
          ),
          VGapPx(16),
          TextButton(
            key: const Key('rate-order-sheet-skip'),
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
            child: Text(
              'Not now',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          VGapPx(4),
          SizedBox(
            width: double.infinity,
            height: r.rh(48),
            child: FilledButton(
              key: const Key('rate-order-sheet-submit'),
              onPressed: _rating == null || _submitting ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.homeNavActive.withValues(
                  alpha: 0.4,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
              ),
              child: _submitting
                  ? SizedBox(
                      width: r.rw(18),
                      height: r.rw(18),
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      'Submit review',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The shop picture and what was ordered, so the rating has a clear subject.
class _RatedOrderSummary extends ConsumerWidget {
  const _RatedOrderSummary({required this.orderId, required this.title});

  final String orderId;
  final Widget title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final active = ref.watch(ordersProvider).activeOrderById(orderId);
    final past = ref
        .watch(pastOrdersProvider)
        .where((order) => order.id == orderId)
        .firstOrNull;
    if (active == null && past == null) return title;

    final items = active?.items ?? past!.items;
    final count = active?.itemCount ?? past?.itemCount ?? items.length;
    final summary = items.isNotEmpty
        ? items.map((item) => '${item.quantity} × ${item.name}').join(', ')
        : active?.productName ?? '$count ${count == 1 ? 'item' : 'items'}';

    return Column(
      children: [
        HomeCardImage(
          width: r.rw(64),
          height: r.rw(64),
          imageColor: active?.imageColor ?? past!.imageColor,
          placeholderIcon: active?.placeholderIcon ?? past!.placeholderIcon,
          imageUrl: active?.imageUrl ?? past?.imageUrl,
          borderRadius: BorderRadius.circular(r.rw(999)),
        ),
        VGapPx(12),
        title,
        VGapPx(4),
        Text(
          summary,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: AppText.caption(context),
        ),
      ],
    );
  }
}
