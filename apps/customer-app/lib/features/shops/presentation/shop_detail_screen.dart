import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/shops_mock_data.dart';
import '../data/shops_models.dart';
import '../../messages/presentation/messages_navigation.dart';
import 'widgets/shop_detail_content.dart';
import 'widgets/shop_detail_header.dart';

class ShopDetailScreen extends StatefulWidget {
  const ShopDetailScreen({
    super.key,
    required this.shopId,
  });

  final String shopId;

  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  ShopDetailTab _selectedTab = ShopDetailTab.about;
  bool _isFavorite = false;

  @override
  Widget build(BuildContext context) {
    final detail = ShopsMockData.detailFor(widget.shopId);
    final shop = detail.shop;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShopDetailHeader(
                shop: shop,
                isFavorite: _isFavorite,
                onFavoriteToggle: () {
                  setState(() => _isFavorite = !_isFavorite);
                },
                onBack: () => context.pop(),
              ),
              VGapPx(16),
              ShopDetailActionButtons(
                onChat: () => openShopChat(context, shop.id),
              ),
              VGapPx(20),
              ShopDetailTabBar(
                selected: _selectedTab,
                onSelected: (tab) => setState(() => _selectedTab = tab),
              ),
              VGapPx(20),
              _TabContent(detail: detail, selectedTab: _selectedTab),
              VGapPx(24),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabContent extends StatelessWidget {
  const _TabContent({
    required this.detail,
    required this.selectedTab,
  });

  final ShopDetail detail;
  final ShopDetailTab selectedTab;

  @override
  Widget build(BuildContext context) {
    return switch (selectedTab) {
      ShopDetailTab.about => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (detail.about != null) ...[
              ShopDetailAboutSection(about: detail.about!),
              VGapPx(20),
            ],
            ShopDetailHighlights(highlights: detail.highlights),
            VGapPx(20),
            ShopDetailProductsSection(products: detail.products),
          ],
        ),
      ShopDetailTab.products => ShopDetailProductsSection(
          products: detail.products,
          showTitle: false,
        ),
      ShopDetailTab.reviews => ShopDetailReviewsSection(shop: detail.shop),
    };
  }
}
