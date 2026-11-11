import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../data/home_feed_models.dart';
import '../../../shops/presentation/shop_navigation.dart';
import 'home_product_card.dart';
import 'home_section_header.dart';
import 'home_seller_card.dart';

class HomeSellersSection extends StatelessWidget {
  const HomeSellersSection({
    super.key,
    required this.sellers,
    this.isLoading = false,
    this.onSeeAll,
  });

  final List<HomeSellerItem> sellers;
  final bool isLoading;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          icon: LucideIcons.store,
          title: 'Top Sellers Nearby',
          subtitle: 'Trusted shops around you',
        ),
        VGapPx(12),
        SizedBox(
          height: HomeSellerCard.cardHeight(r),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: r.homePadding.copyWith(top: 0, bottom: 0),
            physics: isLoading
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            itemCount: isLoading ? 4 : sellers.length,
            separatorBuilder: (context, index) => SizedBox(width: r.rw(10)),
            itemBuilder: (context, index) {
              if (isLoading) {
                return SizedBox(
                  width: r.w(0.44),
                  child: const _SellerCardShell(),
                );
              }
              final seller = sellers[index];
              return SizedBox(
                width: r.w(0.44),
                child: HomeSellerCard(
                  item: seller,
                  onTap: () => openShopDetail(
                    context,
                    seller.shopId ?? _shopIdForSeller(seller.name),
                  ),
                ),
              );
            },
          ),
        ),
        if (!isLoading && onSeeAll != null) ...[
          VGapPx(12),
          Padding(
            padding: r.homePadding.copyWith(top: 0, bottom: 0),
            child: _ViewMoreButton(onTap: onSeeAll!),
          ),
        ],
      ],
    );
  }

  String _shopIdForSeller(String name) {
    return switch (name) {
      'Shiv Electronics' => 'shiv-electronics',
      'Maa Tailors' => 'maa-tailors',
      'Fresh Mart' => 'fresh-mart',
      'City Pharmacy' => 'city-pharmacy',
      'Punjabi Dhaba' => 'punjabi-dhaba',
      'Style Studio' => 'style-studio',
      _ => 'shiv-electronics',
    };
  }
}

class _ViewMoreButton extends StatelessWidget {
  const _ViewMoreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(18)),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: r.rh(13)),
          decoration: BoxDecoration(
            color: AppColors.homeNavActive.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(
              color: AppColors.homeNavActive.withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'View More',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeNavActive,
                ),
              ),
              HGapPx(4),
              Icon(
                LucideIcons.chevronRight,
                size: r.sp(16),
                color: AppColors.homeNavActive,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeProductsSection extends StatelessWidget {
  const HomeProductsSection({
    super.key,
    required this.products,
    this.isLoading = false,
    this.onSeeAll,
  });

  final List<HomeProductItem> products;
  final bool isLoading;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HomeSectionHeader(
          icon: LucideIcons.tag,
          title: 'Top Products Nearby',
          subtitle: 'Best deals picked for you',
          onSeeAll: isLoading ? null : onSeeAll,
        ),
        VGapPx(12),
        SizedBox(
          height: HomeProductCard.gridHeight(r),
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: r.homePadding.copyWith(top: 0, bottom: 0),
            physics: isLoading
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            itemCount: isLoading ? 4 : products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: HomeProductCard.tileWidth(r),
              mainAxisSpacing: r.rw(10),
              crossAxisSpacing: r.rh(14),
            ),
            itemBuilder: (context, index) {
              if (isLoading) {
                return const _ProductCardShell();
              }
              return HomeProductCard(item: products[index]);
            },
          ),
        ),
      ],
    );
  }
}

class _SellerCardShell extends StatelessWidget {
  const _SellerCardShell();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusLg);

    return _HomePulse(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: radius,
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Expanded(child: ColoredBox(color: AppColors.background)),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(10),
                  r.rh(8),
                  r.rw(10),
                  r.rh(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ShellBar(height: r.rh(12), width: r.rw(96)),
                    VGapPx(8),
                    _ShellBar(height: r.rh(10), width: r.rw(64)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductCardShell extends StatelessWidget {
  const _ProductCardShell();

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.rw(26));

    return _HomePulse(
      child: Column(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: radius,
              ),
            ),
          ),
          VGapPx(8),
          _ShellBar(height: r.rh(10), width: r.rw(72)),
        ],
      ),
    );
  }
}

class _ShellBar extends StatelessWidget {
  const _ShellBar({required this.height, required this.width});

  final double height;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: width,
      child: const DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ),
    );
  }
}

class _HomePulse extends StatefulWidget {
  const _HomePulse({required this.child});

  final Widget child;

  @override
  State<_HomePulse> createState() => _HomePulseState();
}

class _HomePulseState extends State<_HomePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: widget.child,
    );
  }
}
