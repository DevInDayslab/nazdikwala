import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../application/orders_provider.dart';
import 'widgets/rate_order_widgets.dart';

class RateOrderScreen extends ConsumerStatefulWidget {
  const RateOrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<RateOrderScreen> createState() => _RateOrderScreenState();
}

class _RateOrderScreenState extends ConsumerState<RateOrderScreen> {
  int _rating = 4;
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

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final order = orders.reviewInfoFor(widget.orderId);

    if (order == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              RateOrderHeader(onBack: () => popOrGoHome(context)),
              const Expanded(child: Center(child: Text('Order not found'))),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            RateOrderHeader(onBack: () => popOrGoHome(context)),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.only(bottom: context.r.rh(16)),
                children: [
                  VGapPx(8),
                  RateOrderProductCard(
                    order: order,
                    rating: _rating,
                    onRatingChanged: (value) {
                      setState(() => _rating = value);
                    },
                  ),
                  VGapPx(12),
                  RateOrderCommentCard(controller: _commentController),
                  VGapPx(20),
                  RateOrderProblemSection(
                    onReportFraud: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Fraud report submitted')),
                      );
                    },
                    onReportFakeListing: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Fake listing report submitted'),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            RateOrderSubmitBar(
              onSubmit: () {
                ref
                    .read(ordersProvider.notifier)
                    .submitReview(
                      widget.orderId,
                      rating: _rating,
                      comment: _commentController.text,
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thank you for your review')),
                );
                context.pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
