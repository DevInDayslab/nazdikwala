import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/product_models.dart';
import '../data/products_mock_data.dart';
import 'widgets/product_detail_widgets.dart';

class ProductDetailScreen extends StatelessWidget {
  const ProductDetailScreen({
    super.key,
    required this.productId,
  });

  final String productId;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final product = ProductsMockData.detailFor(productId);

    return _ProductDetailBody(product: product, r: r);
  }
}

class _ProductDetailBody extends StatefulWidget {
  const _ProductDetailBody({
    required this.product,
    required this.r,
  });

  final ProductDetail product;
  final AppResponsive r;

  @override
  State<_ProductDetailBody> createState() => _ProductDetailBodyState();
}

class _ProductDetailBodyState extends State<_ProductDetailBody> {
  ProductFulfillmentType _fulfillment = ProductFulfillmentType.pickup;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final r = widget.r;

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                r.screenPadding.left,
                r.rh(8),
                r.screenPadding.right,
                0,
              ),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      LucideIcons.arrowLeft,
                      size: r.iconMd,
                      color: AppColors.textPrimary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductBreadcrumbs(items: product.breadcrumbs),
                    VGapPx(12),
                    ProductDetailGallery(product: product),
                    VGapPx(16),
                    ProductDetailInfo(product: product),
                    VGapPx(16),
                    ProductDetailPricingCard(product: product),
                    VGapPx(16),
                    ProductDetailSellerCard(seller: product.seller),
                    VGapPx(20),
                    ProductDetailFulfillmentSection(
                      options: product.fulfillmentOptions,
                      selected: _fulfillment,
                      onSelected: (ProductFulfillmentType value) {
                        setState(() => _fulfillment = value);
                      },
                    ),
                    VGapPx(24),
                  ],
                ),
              ),
            ),
            ProductDetailBottomBar(product: product),
          ],
        ),
      ),
    );
  }
}
