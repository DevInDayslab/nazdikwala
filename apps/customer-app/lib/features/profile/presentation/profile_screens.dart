import 'package:flutter/material.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/location/place_suggestion.dart';
import '../../../core/legal/legal_content.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../products/presentation/product_navigation.dart';
import '../../shops/presentation/shop_navigation.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../messages/presentation/messages_navigation.dart';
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
    final isFirstAddress =
        address == null && ref.read(profileProvider).addresses.isEmpty;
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
        isFirstAddress: isFirstAddress,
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
                content: Text(error.toString().replaceFirst('Exception: ', '')),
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
                                error.toString().replaceFirst(
                                  'Exception: ',
                                  '',
                                ),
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
      child: const SavedList(),
    );
  }
}

/// Saved shops (or the product wishlist without the API). [embedded] lets a
/// parent scroll view do the scrolling.
class SavedList extends ConsumerWidget {
  const SavedList({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final favorites = profile.favorites;
    final wishlist = profile.wishlist;
    final cart = ref.watch(cartProvider);
    final r = context.r;
    final showFavorites = AppConfig.useApi;

    return showFavorites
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
                  shrinkWrap: embedded,
                  physics: embedded
                      ? const NeverScrollableScrollPhysics()
                      : const BouncingScrollPhysics(),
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
                  shrinkWrap: embedded,
                  physics: embedded
                      ? const NeverScrollableScrollPhysics()
                      : const BouncingScrollPhysics(),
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
                ));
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
                          color: AppColors.homeNavActive.withValues(
                            alpha: 0.12,
                          ),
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
                      style: GoogleFonts.figtree(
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
                      style: GoogleFonts.figtree(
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

  Future<void> _emailSupport(BuildContext context) async {
    final launched = await launchUrl(
      Uri(scheme: 'mailto', path: LegalContent.supportEmail),
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Email us at ${LegalContent.supportEmail}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final faqs = ProfileMockData.faqs;

    return ProfileSubScreenScaffold(
      title: 'Help Center',
      child: ListView(
        padding: r.screenPadding.copyWith(top: r.rh(8), bottom: r.rh(32)),
        children: [
          Container(
            padding: EdgeInsets.all(r.rw(18)),
            decoration: BoxDecoration(
              color: AppColors.navy,
              borderRadius: BorderRadius.circular(r.radiusXl),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'How can we help?',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(19),
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      VGapPx(6),
                      Text(
                        'Find quick answers below, or reach our team directly.',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          color: Colors.white.withValues(alpha: 0.78),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                HGapPx(12),
                Container(
                  width: r.rw(52),
                  height: r.rw(52),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.lifeBuoy,
                    size: r.sp(26),
                    color: AppColors.brandOrange,
                  ),
                ),
              ],
            ),
          ),
          VGapPx(14),
          Row(
            children: [
              Expanded(
                child: _HelpContactTile(
                  icon: LucideIcons.messageCircle,
                  title: 'Messages',
                  subtitle: 'Chat with sellers',
                  onTap: () => openMessages(context),
                ),
              ),
              HGapPx(10),
              Expanded(
                child: _HelpContactTile(
                  icon: LucideIcons.mail,
                  title: 'Email us',
                  subtitle: LegalContent.supportEmail,
                  onTap: () => _emailSupport(context),
                ),
              ),
            ],
          ),
          VGapPx(22),
          Text(
            'Frequently asked',
            style: GoogleFonts.figtree(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
              color: AppColors.navy,
            ),
          ),
          VGapPx(10),
          ProfileCard(
            child: Column(
              children: [
                for (var i = 0; i < faqs.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: AppColors.navySoft),
                  _FaqTile(faq: faqs[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HelpContactTile extends StatelessWidget {
  const _HelpContactTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return ProfileCard(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(r.rw(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfileIconTile(icon: icon),
                VGapPx(10),
                Text(
                  title,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
                VGapPx(2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(12),
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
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
          LegalContent.terms,
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            height: 1.6,
            color: AppColors.textSecondary,
          ),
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
              style: GoogleFonts.figtree(
                fontSize: r.sp(16),
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Add an address for faster checkout',
              textAlign: TextAlign.center,
              style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
                                    style: GoogleFonts.figtree(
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
                                      style: GoogleFonts.figtree(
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
                              style: GoogleFonts.figtree(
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
          style: GoogleFonts.figtree(
            fontSize: r.sp(13),
            fontWeight: FontWeight.w500,
            color: color,
          ),
        ),
      ],
    ),
  );
}

String? savedAddressPincodeError(String pincode) {
  final trimmed = pincode.trim();
  if (trimmed.isEmpty) return 'Enter pincode';
  if (!RegExp(r'^\d{6}$').hasMatch(trimmed)) {
    return 'Enter a valid 6-digit pincode';
  }
  return null;
}

/// The add-address form on its own, saving the result as the default.
Future<void> showAddAddressSheet(
  BuildContext context, {
  PlaceSuggestion? prefill,
}) {
  final container = ProviderScope.containerOf(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (sheetContext) => _AddressFormSheet(
      prefill: prefill,
      isFirstAddress: true,
      onSave: (saved) async {
        try {
          await container.read(profileProvider.notifier).addAddress(saved);
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
        } catch (error) {
          if (!sheetContext.mounted) return;
          ScaffoldMessenger.of(sheetContext).showSnackBar(
            SnackBar(
              content: Text(error.toString().replaceFirst('Exception: ', '')),
            ),
          );
        }
      },
    ),
  );
}

class _AddressFormSheet extends ConsumerStatefulWidget {
  const _AddressFormSheet({
    required this.onSave,
    this.address,
    this.isFirstAddress = false,
    this.prefill,
  });

  final SavedAddress? address;
  final PlaceSuggestion? prefill;
  final bool isFirstAddress;
  final Future<void> Function(SavedAddress) onSave;

  @override
  ConsumerState<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends ConsumerState<_AddressFormSheet> {
  double? _latitude;
  double? _longitude;
  var _locating = false;
  var _saving = false;
  String? _locationError;

  late final TextEditingController _labelController;
  late final TextEditingController _houseController;
  late final TextEditingController _streetController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;
  late bool _isDefault;
  String? _labelError;
  String? _houseError;
  String? _streetError;
  String? _cityError;
  String? _pincodeError;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _labelController = TextEditingController(text: address?.label ?? 'Home');
    _houseController = TextEditingController(text: address?.houseNumber ?? '');
    _streetController = TextEditingController(text: address?.street ?? '');
    _cityController = TextEditingController(
      text: address?.city ?? ref.read(onboardingProvider).city,
    );
    _pincodeController = TextEditingController(text: address?.pincode ?? '');
    _isDefault = address?.isDefault ?? widget.isFirstAddress;
    _latitude = address?.latitude;
    _longitude = address?.longitude;
    final prefill = widget.prefill;
    if (prefill != null) {
      _fill(prefill);
    } else if (address == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _useCurrentLocation(onlyEmpty: true);
      });
    }
  }

  /// With [onlyEmpty], whatever the shopper already typed is left alone.
  void _fill(PlaceSuggestion place, {bool onlyEmpty = false}) {
    // With no city the geocoder only echoed the coordinates back.
    if (place.city.isNotEmpty) {
      void put(TextEditingController field, String value) {
        if (!onlyEmpty || field.text.trim().isEmpty) field.text = value;
      }

      put(_streetController, place.name);
      put(_cityController, place.city);
      put(_pincodeController, place.pincode);
    }
    _latitude = place.latitude;
    _longitude = place.longitude;
  }

  Future<void> _useCurrentLocation({bool onlyEmpty = false}) async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final place = await captureDevicePlace(ref);
      if (!mounted) return;
      setState(() {
        _fill(place, onlyEmpty: onlyEmpty);
        if (place.city.isEmpty) {
          _locationError = 'Found you, but not the address. Type it below.';
        }
      });
    } on DeviceLocationException catch (error) {
      if (mounted) setState(() => _locationError = error.message);
    } on Exception {
      if (mounted) {
        setState(() => _locationError = 'Could not detect your location');
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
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

  bool _validate() {
    final label = _labelController.text.trim();
    final house = _houseController.text.trim();
    final street = _streetController.text.trim();
    final city = _cityController.text.trim();
    final pincode = _pincodeController.text.trim();

    final labelError = label.isEmpty ? 'Enter a label (e.g. Home, Work)' : null;
    final houseError = house.isEmpty ? 'Enter house / flat number' : null;
    final streetError = street.isEmpty ? 'Enter street or area' : null;
    final cityError = city.isEmpty ? 'Enter city' : null;
    final pincodeError = savedAddressPincodeError(pincode);

    setState(() {
      _labelError = labelError;
      _houseError = houseError;
      _streetError = streetError;
      _cityError = cityError;
      _pincodeError = pincodeError;
    });

    return labelError == null &&
        houseError == null &&
        streetError == null &&
        cityError == null &&
        pincodeError == null;
  }

  Future<void> _save() async {
    if (_saving || !_validate()) return;

    setState(() => _saving = true);
    // Every new address carries the shopper's location.
    if (widget.address == null && _latitude == null) {
      await _useCurrentLocation(onlyEmpty: true);
      if (!mounted) return;
      if (_latitude == null) {
        setState(() {
          _saving = false;
          _locationError ??= 'Turn on location to save this address.';
        });
        return;
      }
    }

    await widget.onSave(
      SavedAddress(
        id: widget.address?.id ?? '',
        label: _labelController.text.trim(),
        houseNumber: _houseController.text.trim(),
        street: _streetController.text.trim(),
        city: _cityController.text.trim(),
        pincode: _pincodeController.text.trim(),
        isDefault: _isDefault,
        latitude: _latitude,
        longitude: _longitude,
      ),
    );
    if (mounted) setState(() => _saving = false);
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
              style: GoogleFonts.figtree(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(16),
            OutlinedButton.icon(
              key: const Key('address-use-current-location'),
              onPressed: _locating ? null : () => _useCurrentLocation(),
              icon: const Icon(LucideIcons.locateFixed, size: 18),
              label: Text(_locating ? 'Finding you…' : 'Use current location'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.navy,
                minimumSize: Size.fromHeight(r.rh(46)),
              ),
            ),
            if (_locationError != null) ...[
              VGapPx(6),
              Text(
                _locationError!,
                style: AppText.caption(context, color: AppColors.error),
              ),
            ],
            VGapPx(12),
            _AddressSheetField(
              label: 'Label',
              hint: 'e.g. Home, Work',
              controller: _labelController,
              errorText: _labelError,
              onChanged: (_) => setState(() => _labelError = null),
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'House / Flat',
              hint: 'e.g. 24B',
              controller: _houseController,
              errorText: _houseError,
              onChanged: (_) => setState(() => _houseError = null),
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'Street / Area',
              hint: 'e.g. MG Road',
              controller: _streetController,
              errorText: _streetError,
              onChanged: (_) => setState(() => _streetError = null),
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'City',
              hint: 'e.g. Bhopal',
              controller: _cityController,
              errorText: _cityError,
              onChanged: (_) => setState(() => _cityError = null),
            ),
            VGapPx(12),
            _AddressSheetField(
              label: 'Pincode',
              hint: 'e.g. 462001',
              controller: _pincodeController,
              keyboardType: TextInputType.number,
              errorText: _pincodeError,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (_) => setState(() => _pincodeError = null),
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
                          style: GoogleFonts.figtree(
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
                style: GoogleFonts.figtree(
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
    this.errorText,
    this.inputFormatters,
    this.onChanged,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? errorText;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final radius = BorderRadius.circular(r.radiusMd);
    final hasError = errorText != null;
    final borderColor = hasError ? AppColors.error : AppColors.border;
    final focusedColor = hasError ? AppColors.error : AppColors.homeNavActive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.figtree(
            fontSize: r.sp(12),
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        VGapPx(6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          style: GoogleFonts.figtree(
            fontSize: r.sp(14),
            fontWeight: FontWeight.w500,
            color: AppColors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            errorStyle: GoogleFonts.figtree(
              fontSize: r.sp(11),
              fontWeight: FontWeight.w500,
              color: AppColors.error,
            ),
            hintStyle: GoogleFonts.figtree(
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
              borderSide: BorderSide(color: borderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: borderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: BorderSide(color: focusedColor, width: 1.5),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.error),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: radius,
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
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

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(14), r.rw(14), r.rh(14)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.faq.question,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.navy,
                      ),
                    ),
                  ),
                  HGapPx(8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      LucideIcons.chevronDown,
                      size: r.sp(18),
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _expanded
                    ? Padding(
                        padding: EdgeInsets.only(top: r.rh(8)),
                        child: Text(
                          widget.faq.answer,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(13),
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
