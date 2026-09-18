import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../products/presentation/product_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../application/profile_provider.dart';
import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';
import 'widgets/profile_widgets.dart';
import 'widgets/wishlist_widgets.dart';

class SavedAddressesScreen extends ConsumerStatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  ConsumerState<SavedAddressesScreen> createState() =>
      _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends ConsumerState<SavedAddressesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).loadProfile();
    });
  }

  void _openAddressSheet({SavedAddress? address}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusXl),
        ),
      ),
      builder: (context) => _AddressFormSheet(
        address: address,
        onSave: (saved) async {
          final notifier = ref.read(profileProvider.notifier);
          try {
            if (address == null) {
              await notifier.addAddress(saved);
            } else {
              await notifier.updateAddress(saved);
            }
            if (!context.mounted) return;
            Navigator.of(context).pop();
          } catch (error) {
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  error.toString().replaceFirst('Exception: ', ''),
                ),
              ),
            );
          }
        },
      ),
    );
  }

  void _confirmDelete(SavedAddress address) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete address?'),
        content: Text('Remove ${address.label} address from your account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await ref
                    .read(profileProvider.notifier)
                    .deleteAddress(address.id);
                if (!context.mounted) return;
                Navigator.of(context).pop();
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      error.toString().replaceFirst('Exception: ', ''),
                    ),
                  ),
                );
              }
            },
            child: const Text(
              'Delete',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addresses = ref.watch(profileProvider).addresses;
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Saved Addresses',
      child: addresses.isEmpty
          ? _SavedAddressesEmpty(onAdd: () => _openAddressSheet())
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                r.rh(8),
                r.rw(16),
                r.rh(24),
              ),
              children: [
                ...addresses.map((address) {
                  return Padding(
                    padding: EdgeInsets.only(bottom: r.rh(10)),
                    child: _AddressCard(
                      address: address,
                      onEdit: () => _openAddressSheet(address: address),
                      onDelete: () => _confirmDelete(address),
                      onSetDefault: () async {
                        try {
                          await ref
                              .read(profileProvider.notifier)
                              .setDefaultAddress(address.id);
                        } catch (error) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                error
                                    .toString()
                                    .replaceFirst('Exception: ', ''),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  );
                }),
                _AddAddressTile(onTap: () => _openAddressSheet()),
              ],
            ),
    );
  }
}

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final favorites = profile.favorites;
    final wishlist = profile.wishlist;
    final cart = ref.watch(cartProvider);
    final r = context.r;
    final showFavorites = AppConfig.useApi;

    return ProfileSubScreenScaffold(
      title: showFavorites ? 'Saved shops' : 'Your wishlist',
      actions: [
        IconButton(
          onPressed: () => context.go(AppRoutes.search),
          icon: Icon(
            LucideIcons.search,
            size: r.iconMd,
            color: AppColors.textPrimary,
          ),
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: Size(r.rw(40), r.rw(40)),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
        ),
      ],
      child: showFavorites
          ? (favorites.isEmpty
                ? const ProfileEmptyState(
                    title: 'No saved shops yet',
                    subtitle: 'Favorite nearby shops and find them here',
                    icon: LucideIcons.heart,
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(16),
                      r.rh(8),
                      r.rw(16),
                      r.rh(24),
                    ),
                    physics: const BouncingScrollPhysics(),
                    itemCount: favorites.length,
                    separatorBuilder: (_, _) => VGapPx(10),
                    itemBuilder: (context, index) {
                      final shop = favorites[index];
                      return _FavoriteShopCard(
                        shop: shop,
                        onOpen: () => openShopDetail(context, shop.vendorId),
                        onRemove: () {
                          ref
                              .read(profileProvider.notifier)
                              .removeFavorite(shop.vendorId);
                        },
                      );
                    },
                  ))
          : (wishlist.isEmpty
                ? const ProfileEmptyState(
                    title: 'Your wishlist is empty',
                    subtitle: 'Save products you like and find them here',
                    icon: LucideIcons.heart,
                  )
                : GridView.builder(
                    padding: EdgeInsets.fromLTRB(
                      r.rw(16),
                      r.rh(8),
                      r.rw(16),
                      r.rh(24),
                    ),
                    physics: const BouncingScrollPhysics(),
                    itemCount: wishlist.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: r.rh(16),
                      crossAxisSpacing: r.rw(14),
                      mainAxisExtent: r.rh(318),
                    ),
                    itemBuilder: (context, index) {
                      final item = wishlist[index];
                      final product = resolveWishlistProduct(item);
                      final quantity = cart.quantityFor(
                        sellerId: product.seller.shopId,
                        productId: item.productId,
                      );
                      return WishlistProductCard(
                        item: item,
                        quantity: quantity,
                        onOpen: () => openProductDetail(
                          context,
                          item.productId,
                          product: product,
                        ),
                        onRemove: () {
                          ref
                              .read(profileProvider.notifier)
                              .removeWishlistItem(item.id);
                        },
                        onAdd: () {
                          addProductToCart(context, ref, product);
                        },
                        onIncrement: () {
                          ref
                              .read(cartProvider.notifier)
                              .incrementQuantity(
                                '${product.seller.shopId}::${item.productId}',
                              );
                        },
                        onDecrement: () {
                          ref
                              .read(cartProvider.notifier)
                              .decrementQuantity(
                                '${product.seller.shopId}::${item.productId}',
                              );
                        },
                      );
                    },
                  )),
    );
  }
}

class ProductWishlistScreen extends ConsumerWidget {
  const ProductWishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(profileProvider).wishlist;
    final cart = ref.watch(cartProvider);
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Your wishlist',
      child: wishlist.isEmpty
          ? const ProfileEmptyState(
              title: 'Your wishlist is empty',
              subtitle: 'Save products you like and find them here',
              icon: LucideIcons.heart,
            )
          : GridView.builder(
              padding: EdgeInsets.fromLTRB(
                r.rw(16),
                r.rh(8),
                r.rw(16),
                r.rh(24),
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: wishlist.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: r.rh(16),
                crossAxisSpacing: r.rw(14),
                mainAxisExtent: r.rh(318),
              ),
              itemBuilder: (context, index) {
                final item = wishlist[index];
                final product = resolveWishlistProduct(item);
                final quantity = cart.quantityFor(
                  sellerId: product.seller.shopId,
                  productId: item.productId,
                );
                return WishlistProductCard(
                  item: item,
                  quantity: quantity,
                  onOpen: () => openProductDetail(
                    context,
                    item.productId,
                    product: product,
                  ),
                  onRemove: () {
                    ref.read(profileProvider.notifier).removeWishlistItem(item.id);
                  },
                  onAdd: () {
                    addProductToCart(context, ref, product);
                  },
                  onIncrement: () {
                    ref.read(cartProvider.notifier).incrementQuantity(
                      '${product.seller.shopId}::${item.productId}',
                    );
                  },
                  onDecrement: () {
                    ref.read(cartProvider.notifier).decrementQuantity(
                      '${product.seller.shopId}::${item.productId}',
                    );
                  },
                );
              },
            ),
    );
  }
}

class _FavoriteShopCard extends StatelessWidget {
  const _FavoriteShopCard({
    required this.shop,
    required this.onOpen,
    required this.onRemove,
  });

  final FavoriteShop shop;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.all(r.rw(12)),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: SizedBox(
                  width: r.rw(56),
                  height: r.rw(56),
                  child: shop.imageUrl != null && shop.imageUrl!.isNotEmpty
                      ? cachedRemoteImage(
                          context: context,
                          url: shop.imageUrl!,
                          width: r.rw(56),
                          height: r.rw(56),
                        )
                      : ColoredBox(
                          color: AppColors.homeNavActive.withValues(alpha: 0.12),
                          child: Icon(
                            LucideIcons.store,
                            color: AppColors.homeNavActive,
                            size: r.iconMd,
                          ),
                        ),
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    VGapPx(2),
                    Text(
                      shop.locality?.isNotEmpty == true
                          ? shop.locality!
                          : (shop.nazdikwalaId ?? 'Saved shop'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: Icon(
                  LucideIcons.heart,
                  color: AppColors.brandOrange,
                  size: r.iconSm,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HelpCenterScreen extends StatelessWidget {
  const HelpCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ProfileSubScreenScaffold(
      title: 'Help Center',
      child: ListView(
        padding: context.r.screenPadding.copyWith(
          top: context.r.rh(12),
          bottom: context.r.rh(24),
        ),
        children: ProfileMockData.faqs
            .map((faq) => _FaqTile(faq: faq))
            .toList(),
      ),
    );
  }
}

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Terms & Conditions',
      child: SingleChildScrollView(
        padding: r.screenPadding.copyWith(top: r.rh(12), bottom: r.rh(24)),
        child: Text(
          ProfileMockData.termsText,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            height: 1.6,
            color: AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class PremiumUpgradeScreen extends ConsumerStatefulWidget {
  const PremiumUpgradeScreen({super.key});

  @override
  ConsumerState<PremiumUpgradeScreen> createState() =>
      _PremiumUpgradeScreenState();
}

class _PremiumUpgradeScreenState extends ConsumerState<PremiumUpgradeScreen> {
  var _busy = false;
  var _method = _PremiumPayMethod.razorpay;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).refreshSubscription();
      ref.read(profileProvider.notifier).refreshWallet();
    });
  }

  Future<void> _cancelPremium() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(profileProvider.notifier).cancelPremiumSubscription();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Premium cancelled')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_premiumError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmUpgrade() async {
    if (_busy) return;
    final profile = ref.read(profileProvider);
    final priceRupees = (profile.premiumPriceMinor / 100).round();
    final canAffordWallet = profile.walletBalance >= priceRupees;
    if (_method == _PremiumPayMethod.wallet && !canAffordWallet) {
      context.push(AppRoutes.profileWallet);
      return;
    }
    if (_method == _PremiumPayMethod.wallet) {
      await _payWithWallet();
      return;
    }
    await _upgradePremium();
  }

  Future<void> _payWithWallet() async {
    if (_busy) return;
    if (!AppConfig.useApi) {
      ref.read(profileProvider.notifier).upgradeToPremium();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome to Premium!')),
      );
      context.pop();
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(profileProvider.notifier).payPremiumWithWallet();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome to Premium!')),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_premiumError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _upgradePremium() async {
    if (_busy) return;
    if (!AppConfig.useApi) {
      ref.read(profileProvider.notifier).upgradeToPremium();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome to Premium!')),
      );
      context.pop();
      return;
    }

    setState(() => _busy = true);
    try {
      final session = await ref
          .read(profileProvider.notifier)
          .startPremiumCheckout();
      if (session.alreadyActive) {
        await ref.read(profileProvider.notifier).applyPremiumFromServer();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Welcome to Premium!')),
        );
        context.pop();
        return;
      }

      final profile = ref.read(profileProvider);
      final onboarding = ref.read(onboardingProvider);
      final paid = await RazorpayCheckout().open(
        keyId: session.keyId,
        amountMinor: session.amountMinor,
        subscriptionId: session.razorpaySubscriptionId,
        name: 'Nazdikwala Premium',
        contact: profile.phone.isNotEmpty
            ? profile.phone
            : onboarding.phoneNumber,
        email: profile.email,
        customerName: profile.name.isNotEmpty
            ? profile.name
            : onboarding.fullName,
      );
      await ref.read(profileProvider.notifier).confirmPremiumCheckout(
            razorpaySubscriptionId: session.razorpaySubscriptionId,
            razorpayPaymentId: paid.paymentId,
            razorpaySignature: paid.signature,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Welcome to Premium!')),
      );
      context.pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_premiumError(error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final isPremium = profile.isPremium;
    final r = context.r;
    final priceRupees = (profile.premiumPriceMinor / 100).round();
    final canAffordWallet = profile.walletBalance >= priceRupees;

    if (isPremium) {
      final expiry = profile.premiumExpiresAt;
      final subtitle = [
        if (profile.premiumPlanName != null) profile.premiumPlanName!,
        if (expiry != null)
          'Expires ${expiry.day}/${expiry.month}/${expiry.year}',
      ].join(' · ');
      return ProfileSubScreenScaffold(
        title: 'Premium',
        child: Padding(
          padding: r.screenPadding.copyWith(top: r.rh(12)),
          child: Column(
            children: [
              ProfileEmptyState(
                title: 'You are already Premium',
                subtitle: subtitle.isEmpty
                    ? 'Enjoy city-wide search and unlimited results'
                    : subtitle,
                icon: LucideIcons.crown,
              ),
              VGapPx(16),
              OutlinedButton(
                onPressed: _busy ? null : _cancelPremium,
                child: Text(_busy ? 'Cancelling…' : 'Cancel Premium'),
              ),
            ],
          ),
        ),
      );
    }

    final ctaLabel = _busy
        ? (_method == _PremiumPayMethod.wallet
            ? 'Paying…'
            : 'Opening Razorpay…')
        : _method == _PremiumPayMethod.wallet && !canAffordWallet
            ? 'Add money'
            : _method == _PremiumPayMethod.wallet
                ? 'Pay ₹$priceRupees from wallet'
                : 'Pay ₹$priceRupees with Razorpay';

    return ProfileSubScreenScaffold(
      title: 'Go Premium',
      child: ListView(
        padding: r.screenPadding.copyWith(top: r.rh(12), bottom: r.rh(24)),
        children: [
          _PremiumFeature(
            icon: LucideIcons.search,
            title: 'City-wide search',
            subtitle: 'Discover sellers beyond your immediate area',
          ),
          VGapPx(10),
          _PremiumFeature(
            icon: LucideIcons.infinity,
            title: 'Unlimited results',
            subtitle: 'No caps on listings and comparisons',
          ),
          VGapPx(10),
          _PremiumFeature(
            icon: LucideIcons.chartLine,
            title: 'Price history',
            subtitle: 'Track price trends before you buy',
          ),
          VGapPx(20),
          Text(
            'Payment method',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          _PremiumPayMethodCard(
            selected: _method == _PremiumPayMethod.razorpay,
            icon: LucideIcons.creditCard,
            title: 'Pay with Razorpay',
            subtitle: 'UPI, cards, or netbanking · auto-renews monthly',
            onTap: _busy
                ? null
                : () => setState(() => _method = _PremiumPayMethod.razorpay),
          ),
          VGapPx(10),
          _PremiumPayMethodCard(
            selected: _method == _PremiumPayMethod.wallet,
            enabled: canAffordWallet,
            icon: LucideIcons.wallet,
            title: 'Pay with Wallet',
            subtitle: canAffordWallet
                ? '₹${profile.walletBalance} available · ₹$priceRupees this month'
                : 'Need ₹${priceRupees - profile.walletBalance} more · ₹${profile.walletBalance} available',
            actionLabel: canAffordWallet ? null : 'Add money',
            onAction: canAffordWallet
                ? null
                : () => context.push(AppRoutes.profileWallet),
            onTap: _busy || !canAffordWallet
                ? null
                : () => setState(() => _method = _PremiumPayMethod.wallet),
          ),
          VGapPx(20),
          FilledButton(
            onPressed: _busy ? null : _confirmUpgrade,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              minimumSize: Size(double.infinity, r.rh(48)),
            ),
            child: Text(
              ctaLabel,
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

String _premiumError(Object error) {
  final message = error.toString().replaceFirst('Exception: ', '');
  if (message.contains('INSUFFICIENT_WALLET')) {
    return 'Wallet balance is too low for Premium';
  }
  return message;
}

enum _PremiumPayMethod { razorpay, wallet }

class _PremiumPayMethodCard extends StatelessWidget {
  const _PremiumPayMethodCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.enabled = true,
    this.actionLabel,
    this.onAction,
    this.onTap,
  });

  final bool selected;
  final bool enabled;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final active = selected && enabled;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: Ink(
        padding: EdgeInsets.all(r.rw(14)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusLg),
          border: Border.all(
            color: active ? AppColors.homeNavActive : AppColors.border,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: r.rw(18),
              height: r.rw(18),
              margin: EdgeInsets.only(top: r.rh(2)),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: active ? AppColors.homeNavActive : AppColors.border,
                  width: 2,
                ),
              ),
              child: active
                  ? Center(
                      child: Container(
                        width: r.rw(8),
                        height: r.rw(8),
                        decoration: const BoxDecoration(
                          color: AppColors.homeNavActive,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            HGapPx(10),
            Icon(
              icon,
              color: enabled ? AppColors.homeNavActive : AppColors.textMuted,
              size: r.sp(18),
            ),
            HGapPx(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: enabled
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    VGapPx(6),
                    GestureDetector(
                      onTap: onAction,
                      child: Text(
                        actionLabel!,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w700,
                          color: AppColors.brandOrange,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _AddressAction { edit, setDefault, delete }

IconData _iconForAddressLabel(String label) {
  final value = label.toLowerCase();
  if (value.contains('home')) {
    return LucideIcons.house;
  }
  if (value.contains('work') || value.contains('office')) {
    return LucideIcons.briefcase;
  }
  return LucideIcons.mapPin;
}

class _SavedAddressesEmpty extends StatelessWidget {
  const _SavedAddressesEmpty({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Center(
      child: Padding(
        padding: r.screenPadding,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: r.rw(64),
              height: r.rw(64),
              decoration: const BoxDecoration(
                color: AppColors.searchChipBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.mapPin,
                size: r.sp(26),
                color: AppColors.homeNavActive,
              ),
            ),
            VGapPx(16),
            Text(
              'No saved addresses',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Add an address for faster checkout',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            VGapPx(20),
            FilledButton.icon(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                minimumSize: Size(r.rw(180), r.rh(44)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
              ),
              icon: Icon(LucideIcons.plus, size: r.sp(16), color: Colors.white),
              label: Text(
                'Add address',
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddAddressTile extends StatelessWidget {
  const _AddAddressTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(14),
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
          ),
          child: Row(
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: const BoxDecoration(
                  color: AppColors.searchChipBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.plus,
                  size: r.sp(18),
                  color: AppColors.homeNavActive,
                ),
              ),
              HGapPx(12),
              Text(
                'Add new address',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w600,
                  color: AppColors.homeNavActive,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  final SavedAddress address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final icon = _iconForAddressLabel(address.label);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onEdit,
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(r.radiusLg),
                ),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.rw(14),
                    r.rh(14),
                    r.rw(8),
                    r.rh(14),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: r.rw(40),
                        height: r.rw(40),
                        decoration: BoxDecoration(
                          color: address.isDefault
                              ? AppColors.searchChipBg
                              : const Color(0xFFF3F4F6),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          size: r.sp(18),
                          color: address.isDefault
                              ? AppColors.homeNavActive
                              : AppColors.textSecondary,
                        ),
                      ),
                      HGapPx(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    address.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: r.sp(14),
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                if (address.isDefault) ...[
                                  HGapPx(8),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: r.rw(8),
                                      vertical: r.rh(3),
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.searchChipBg,
                                      borderRadius: BorderRadius.circular(
                                        r.rw(999),
                                      ),
                                    ),
                                    child: Text(
                                      'Default',
                                      style: GoogleFonts.inter(
                                        fontSize: r.sp(10),
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.homeNavActive,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            VGapPx(6),
                            Text(
                              address.fullLine,
                              style: GoogleFonts.inter(
                                fontSize: r.sp(12),
                                fontWeight: FontWeight.w400,
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: r.rh(6), right: r.rw(4)),
            child: PopupMenuButton<_AddressAction>(
              tooltip: 'Address options',
              padding: EdgeInsets.zero,
              offset: Offset(0, r.rh(36)),
              color: AppColors.surface,
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              icon: Icon(
                LucideIcons.ellipsis,
                size: r.sp(18),
                color: AppColors.textMuted,
              ),
              onSelected: (action) {
                switch (action) {
                  case _AddressAction.edit:
                    onEdit();
                  case _AddressAction.setDefault:
                    onSetDefault();
                  case _AddressAction.delete:
                    onDelete();
                }
              },
              itemBuilder: (context) => [
                _addressMenuItem(
                  context,
                  value: _AddressAction.edit,
                  icon: LucideIcons.pencil,
                  label: 'Edit',
                ),
                if (!address.isDefault)
                  _addressMenuItem(
                    context,
                    value: _AddressAction.setDefault,
                    icon: LucideIcons.check,
                    label: 'Set as default',
                  ),
                _addressMenuItem(
                  context,
                  value: _AddressAction.delete,
                  icon: LucideIcons.trash2,
                  label: 'Delete',
                  isDestructive: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

PopupMenuItem<_AddressAction> _addressMenuItem(
  BuildContext context, {
  required _AddressAction value,
  required IconData icon,
  required String label,
  bool isDestructive = false,
}) {
  final r = context.r;
  final color = isDestructive ? AppColors.error : AppColors.textPrimary;

  return PopupMenuItem<_AddressAction>(
    value: value,
    child: Row(
      children: [
        Icon(icon, size: r.sp(16), color: color),
        HGapPx(10),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _AddressFormSheet extends StatefulWidget {
  const _AddressFormSheet({required this.onSave, this.address});

  final SavedAddress? address;
  final Future<void> Function(SavedAddress) onSave;

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  late final TextEditingController _labelController;
  late final TextEditingController _houseController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;
  late bool _isDefault;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _labelController = TextEditingController(text: address?.label ?? 'Home');
    _houseController = TextEditingController(text: address?.houseNumber ?? '');
    _streetController = TextEditingController(text: address?.street ?? '');
    _cityController = TextEditingController(text: address?.city ?? 'Bhopal');
    _pincodeController = TextEditingController(text: address?.pincode ?? '');
    _isDefault = address?.isDefault ?? false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _houseController.dispose();
    _streetController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await widget.onSave(
      SavedAddress(
        id: widget.address?.id ?? '',
        label: _labelController.text.trim(),
        houseNumber: _houseController.text.trim(),
        street: _streetController.text.trim(),
        city: _cityController.text.trim(),
        pincode: _pincodeController.text.trim(),
        isDefault: _isDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.only(
        left: r.rw(16),
        right: r.rw(16),
        top: r.rh(10),
        bottom: MediaQuery.viewInsetsOf(context).bottom + r.rh(16),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: r.rw(36),
                height: r.rh(4),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(r.rw(999)),
                ),
              ),
            ),
            VGapPx(16),
            Text(
              widget.address == null ? 'Add address' : 'Edit address',
              style: GoogleFonts.inter(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(16),
            _AddressSheetField(
              label: 'Label',
              hint: 'e.g. Home, Work',
              controller: _labelController,
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'House / Flat',
              hint: 'e.g. 24B',
              controller: _houseController,
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'Street / Area',
              hint: 'e.g. MG Road',
              controller: _streetController,
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'City',
              hint: 'e.g. Bhopal',
              controller: _cityController,
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'Pincode',
              hint: 'e.g. 462001',
              controller: _pincodeController,
              keyboardType: TextInputType.number,
            ),
            VGapPx(8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => _isDefault = !_isDefault),
                borderRadius: BorderRadius.circular(r.radiusMd),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: r.rh(6)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Set as default',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _isDefault,
                        activeThumbColor: AppColors.homeNavActive,
                        onChanged: (value) =>
                            setState(() => _isDefault = value),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            VGapPx(12),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.homeNavActive,
                minimumSize: Size(double.infinity, r.rh(48)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(r.radiusLg),
                ),
              ),
              child: Text(
                'Save address',
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddressSheetField extends StatelessWidget {
  const _AddressSheetField({
    required this.label,
    required this.hint,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusMd);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        VGapPx(6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: GoogleFonts.inter(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.background,
            contentPadding: EdgeInsets.symmetric(
              horizontal: r.rw(14),
              vertical: r.rh(14),
            ),
            border: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(
                color: AppColors.homeNavActive,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _FaqTile extends StatefulWidget {
  const _FaqTile({required this.faq});

  final FaqItem faq;

  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      margin: EdgeInsets.only(bottom: r.rh(8)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: ExpansionTile(
        title: Text(
          widget.faq.question,
          style: GoogleFonts.inter(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w600,
          ),
        ),
        initiallyExpanded: _expanded,
        onExpansionChanged: (value) => setState(() => _expanded = value),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(r.rw(16), 0, r.rw(16), r.rh(12)),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.faq.answer,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumFeature extends StatelessWidget {
  const _PremiumFeature({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.homeNavActive),
          HGapPx(12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
