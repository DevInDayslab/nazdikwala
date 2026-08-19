import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../../shops/data/shops_mock_data.dart';
import '../application/cart_provider.dart';
import '../application/checkout_delivery_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../data/cart_models.dart';
import '../data/checkout_mock_data.dart';
import 'widgets/checkout_confirmation_widgets.dart';

class CheckoutConfirmationScreen extends ConsumerStatefulWidget {
  const CheckoutConfirmationScreen({
    super.key,
    required this.sellerId,
  });

  final String sellerId;

  @override
  ConsumerState<CheckoutConfirmationScreen> createState() =>
      _CheckoutConfirmationScreenState();
}

class _CheckoutConfirmationScreenState
    extends ConsumerState<CheckoutConfirmationScreen> {
  SellerTokenPaymentTab _paymentTab = SellerTokenPaymentTab.upi;
  bool _hasMarkedPaid = false;
  late final String _lockedAt;
  late final String _notifiedAt;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _lockedAt = formatClockTime(now);
    _notifiedAt = _lockedAt;
  }

  CartSellerGroup? _sellerGroup(CartState cart) {
    for (final group in cart.sellerGroups) {
      if (group.sellerId == widget.sellerId) {
        return group;
      }
    }
    return null;
  }

  void _copyUpi(String upiId) {
    Clipboard.setData(ClipboardData(text: upiId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('UPI ID copied')),
    );
  }

  void _markPaid() {
    setState(() => _hasMarkedPaid = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Seller will confirm your payment shortly')),
    );
  }

  String _formatAddress(OnboardingState profile) {
    final name = profile.fullName.isNotEmpty
        ? profile.fullName
        : 'Rahul Sharma';
    final street = profile.street.isNotEmpty
        ? profile.street.replaceAll(' Zone 2', '')
        : 'MP Nagar';
    final city = profile.city.isNotEmpty ? profile.city : 'Bhopal';
    final pincode = profile.pincode.isNotEmpty ? profile.pincode : '462011';

    return '$name, $street, $city, $pincode';
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final profile = ref.watch(onboardingProvider);
    final deliverySelection =
        watchCheckoutDeliverySelection(ref, widget.sellerId);
    final group = _sellerGroup(cart);

    if (group == null || group.items.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.homeBg,
        body: SafeArea(
          child: Column(
            children: [
              _ConfirmationHeader(onBack: () => context.pop()),
              const Expanded(
                child: Center(child: Text('Order details not found.')),
              ),
            ],
          ),
        ),
      );
    }

    final primaryItem = group.items.first;
    final shop = ShopsMockData.shopById(widget.sellerId);
    final upiId = CheckoutMockData.sellerUpiId(widget.sellerId);
    final bankDetails = CheckoutMockData.sellerBankAccount(widget.sellerId);
    final deliveryConfig = checkoutDeliveryConfigFor(group);
    final resolvedSelection = resolveCheckoutDeliverySelection(
      selection: deliverySelection,
      config: deliveryConfig,
    );
    final deliveryFee = checkoutDeliveryFee(
      group: group,
      selection: resolvedSelection,
    );
    final payableAmount = checkoutTotalPayable(
      group: group,
      selection: resolvedSelection,
    );
    final deliveryLabel = checkoutDeliverySummaryLabel(
      selection: resolvedSelection,
      config: deliveryConfig,
    );

    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        child: Column(
          children: [
            _ConfirmationHeader(onBack: () => context.pop()),
            VGapPx(12),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  DealLockedBanner(
                    timestamp: _lockedAt,
                    paymentMarked: _hasMarkedPaid,
                  ),
                  VGapPx(12),
                  ConfirmationProductCard(
                    group: group,
                    deliveryFee: deliveryFee,
                    totalPayable: payableAmount,
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '1. Delivery option'),
                  VGapPx(8),
                  ConfirmationDeliveryCard(
                    label: deliveryLabel,
                    isDelivery: resolvedSelection.isDelivery,
                    addressLine: resolvedSelection.isDelivery
                        ? _formatAddress(profile)
                        : null,
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '2. Connect with seller'),
                  VGapPx(8),
                  ConfirmationConnectSellerCard(
                    sellerName: group.sellerName,
                    imageColor: shop?.imageColor ?? primaryItem.imageColor,
                    placeholderIcon:
                        shop?.placeholderIcon ?? primaryItem.placeholderIcon,
                    imageUrl: shop?.imageUrl,
                    onChat: () => openShopChat(context, widget.sellerId),
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(title: '3. Pay token to seller'),
                  VGapPx(8),
                  ConfirmationTokenPaymentCard(
                    selectedTab: _paymentTab,
                    onTabSelected: (tab) => setState(() => _paymentTab = tab),
                    upiId: upiId,
                    bankDetails: bankDetails,
                    tokenAmount: payableAmount,
                    onCopyUpi: () => _copyUpi(upiId),
                    onMarkPaid: _markPaid,
                    hasMarkedPaid: _hasMarkedPaid,
                  ),
                  VGapPx(16),
                  const ConfirmationSectionTitle(
                    title: '4. Waiting for confirmation',
                  ),
                  VGapPx(8),
                  ConfirmationWaitingCard(
                    timestamp: _notifiedAt,
                    sellerNotified: _hasMarkedPaid,
                  ),
                  VGapPx(24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmationHeader extends StatelessWidget {
  const _ConfirmationHeader({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(4)),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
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
    );
  }
}
