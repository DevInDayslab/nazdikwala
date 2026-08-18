import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../home/presentation/widgets/home_card_image.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/data/orders_formatters.dart';
import '../application/profile_provider.dart';
import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';
import 'profile_screen.dart';
import 'widgets/profile_widgets.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  var _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) {
      return;
    }
    final onboarding = ref.read(onboardingProvider);
    final profile = ref.read(profileProvider);
    _nameController.text =
        onboarding.fullName.isNotEmpty ? onboarding.fullName : 'Rahul Sharma';
    _emailController.text = profile.email;
    _initialized = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isEmpty || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name and email are required')),
      );
      return;
    }

    ref.read(onboardingProvider.notifier).setFullName(name);
    ref.read(profileProvider.notifier).updateEmail(email);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated')),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final phone = ProfileScreen.formatPhone(
      ref.watch(onboardingProvider).phoneNumber,
    );

    return ProfileSubScreenScaffold(
      title: 'Edit Profile',
      child: ListView(
        padding: r.screenPadding.copyWith(top: r.rh(12), bottom: r.rh(24)),
        children: [
          _ProfileTextField(label: 'Full name', controller: _nameController),
          VGapPx(12),
          _ProfileTextField(
            label: 'Email',
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
          ),
          VGapPx(12),
          _ProfileLockedField(
            label: 'Mobile number',
            value: phone,
            hint: 'Your account primary key — cannot be changed',
          ),
          VGapPx(20),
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
              'Save changes',
              style: GoogleFonts.inter(
                fontSize: r.sp(14),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SavedAddressesScreen extends ConsumerStatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  ConsumerState<SavedAddressesScreen> createState() =>
      _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends ConsumerState<SavedAddressesScreen> {
  void _openAddressSheet({SavedAddress? address}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.r.radiusLg),
        ),
      ),
      builder: (context) => _AddressFormSheet(
        address: address,
        onSave: (saved) {
          final notifier = ref.read(profileProvider.notifier);
          if (address == null) {
            notifier.addAddress(saved);
          } else {
            notifier.updateAddress(saved);
          }
          Navigator.of(context).pop();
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
            onPressed: () {
              ref.read(profileProvider.notifier).deleteAddress(address.id);
              Navigator.of(context).pop();
            },
            child: const Text('Delete'),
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
      floatingAction: FloatingActionButton.extended(
        onPressed: () => _openAddressSheet(),
        backgroundColor: AppColors.homeNavActive,
        icon: const Icon(LucideIcons.plus, color: Colors.white),
        label: Text(
          'Add',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
      child: addresses.isEmpty
          ? const ProfileEmptyState(
              title: 'No saved addresses',
              subtitle: 'Add an address for faster checkout',
              icon: LucideIcons.mapPin,
            )
          : ListView.separated(
              padding: EdgeInsets.only(
                left: r.rw(16),
                right: r.rw(16),
                top: r.rh(12),
                bottom: r.rh(88),
              ),
              itemCount: addresses.length,
              separatorBuilder: (_, _) => VGapPx(10),
              itemBuilder: (context, index) {
                final address = addresses[index];
                return _AddressCard(
                  address: address,
                  onEdit: () => _openAddressSheet(address: address),
                  onDelete: () => _confirmDelete(address),
                  onSetDefault: () {
                    ref
                        .read(profileProvider.notifier)
                        .setDefaultAddress(address.id);
                  },
                );
              },
            ),
    );
  }
}

class WishlistScreen extends ConsumerWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(profileProvider).wishlist;
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Wishlist',
      child: wishlist.isEmpty
          ? const ProfileEmptyState(
              title: 'Your wishlist is empty',
              subtitle: 'Save products you like and find them here',
              icon: LucideIcons.heart,
            )
          : ListView.separated(
              padding: r.screenPadding.copyWith(
                top: r.rh(12),
                bottom: r.rh(24),
              ),
              itemCount: wishlist.length,
              separatorBuilder: (_, _) => VGapPx(10),
              itemBuilder: (context, index) {
                final item = wishlist[index];
                return _WishlistCard(
                  item: item,
                  onRemove: () {
                    ref
                        .read(profileProvider.notifier)
                        .removeWishlistItem(item.id);
                  },
                  onOpen: () {
                    context.push(AppRoutes.productDetailPath(item.productId));
                  },
                );
              },
            ),
    );
  }
}

class AdWalletScreen extends ConsumerStatefulWidget {
  const AdWalletScreen({super.key});

  @override
  ConsumerState<AdWalletScreen> createState() => _AdWalletScreenState();
}

class _AdWalletScreenState extends ConsumerState<AdWalletScreen> {
  void _topUp() {
    ref.read(profileProvider.notifier).addWalletTopUp(200);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('₹200 added to wallet')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final r = context.r;

    return ProfileSubScreenScaffold(
      title: 'Ad Wallet',
      child: ListView(
        padding: r.screenPadding.copyWith(top: r.rh(12), bottom: r.rh(24)),
        children: [
          Container(
            padding: EdgeInsets.all(r.rw(16)),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2A2D7A), Color(0xFF4B4FA8)],
              ),
              borderRadius: BorderRadius.circular(r.radiusLg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Available balance',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(12),
                    color: Colors.white.withValues(alpha: 0.75),
                  ),
                ),
                VGapPx(6),
                Text(
                  OrdersFormatters.inr(profile.walletBalance),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(28),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                VGapPx(14),
                FilledButton(
                  onPressed: _topUp,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandOrange,
                  ),
                  child: const Text('Top up ₹200'),
                ),
              ],
            ),
          ),
          VGapPx(16),
          Text(
            'Recent activity',
            style: GoogleFonts.inter(
              fontSize: r.sp(14),
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          VGapPx(10),
          ...profile.transactions.map((txn) {
            final isCredit = txn.amount > 0;
            return Container(
              margin: EdgeInsets.only(bottom: r.rh(8)),
              padding: EdgeInsets.all(r.rw(12)),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(r.radiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Icon(
                    isCredit ? LucideIcons.arrowDownLeft : LucideIcons.arrowUpRight,
                    color: isCredit ? AppColors.promoGreen : AppColors.error,
                  ),
                  HGapPx(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          txn.title,
                          style: GoogleFonts.inter(
                            fontSize: r.sp(13),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${txn.date.day}/${txn.date.month}/${txn.date.year}',
                          style: GoogleFonts.inter(
                            fontSize: r.sp(11),
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${isCredit ? '+' : '-'}${OrdersFormatters.inr(txn.amount.abs())}',
                    style: GoogleFonts.inter(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      color: isCredit ? AppColors.promoGreen : AppColors.error,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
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

class PremiumUpgradeScreen extends ConsumerWidget {
  const PremiumUpgradeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPremium = ref.watch(profileProvider).isPremium;
    final r = context.r;

    if (isPremium) {
      return ProfileSubScreenScaffold(
        title: 'Premium',
        child: const ProfileEmptyState(
          title: 'You are already Premium',
          subtitle: 'Enjoy city-wide search and unlimited results',
          icon: LucideIcons.crown,
        ),
      );
    }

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
          FilledButton(
            onPressed: () {
              ref.read(profileProvider.notifier).upgradeToPremium();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Welcome to Premium!')),
              );
              context.pop();
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              minimumSize: Size(double.infinity, r.rh(48)),
            ),
            child: Text(
              'Upgrade for ₹99/month',
              style: GoogleFonts.inter(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.label,
    required this.controller,
    this.keyboardType,
  });

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
          decoration: InputDecoration(
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(r.radiusMd),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileLockedField extends StatelessWidget {
  const _ProfileLockedField({
    required this.label,
    required this.value,
    required this.hint,
  });

  final String label;
  final String value;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: r.rw(14),
            vertical: r.rh(14),
          ),
          decoration: BoxDecoration(
            color: AppColors.homeBg,
            borderRadius: BorderRadius.circular(r.radiusMd),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(14),
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Icon(
                LucideIcons.lock,
                size: r.sp(16),
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
        VGapPx(6),
        Text(
          hint,
          style: GoogleFonts.inter(
            fontSize: r.sp(11),
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
            height: 1.35,
          ),
        ),
      ],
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

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(
          color: address.isDefault
              ? AppColors.homeNavActive.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                address.label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (address.isDefault) ...[
                HGapPx(8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(8),
                    vertical: r.rh(2),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.searchChipBg,
                    borderRadius: BorderRadius.circular(r.rw(999)),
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
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          VGapPx(12),
          Row(
            children: [
              TextButton(onPressed: onEdit, child: const Text('Edit')),
              if (!address.isDefault)
                TextButton(onPressed: onSetDefault, child: const Text('Set default')),
              TextButton(
                onPressed: onDelete,
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressFormSheet extends StatefulWidget {
  const _AddressFormSheet({
    required this.onSave,
    this.address,
  });

  final SavedAddress? address;
  final ValueChanged<SavedAddress> onSave;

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

  void _save() {
    widget.onSave(
      SavedAddress(
        id: widget.address?.id ??
            'addr-${DateTime.now().millisecondsSinceEpoch}',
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
        top: r.rh(16),
        bottom: MediaQuery.viewInsetsOf(context).bottom + r.rh(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.address == null ? 'Add address' : 'Edit address',
            style: GoogleFonts.inter(
              fontSize: r.sp(16),
              fontWeight: FontWeight.w800,
            ),
          ),
          VGapPx(12),
          _ProfileTextField(label: 'Label', controller: _labelController),
          VGapPx(10),
          _ProfileTextField(label: 'House / Flat', controller: _houseController),
          VGapPx(10),
          _ProfileTextField(label: 'Street / Area', controller: _streetController),
          VGapPx(10),
          _ProfileTextField(label: 'City', controller: _cityController),
          VGapPx(10),
          _ProfileTextField(label: 'Pincode', controller: _pincodeController),
          VGapPx(8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Set as default'),
            value: _isDefault,
            onChanged: (value) => setState(() => _isDefault = value),
          ),
          VGapPx(8),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.homeNavActive,
              minimumSize: Size(double.infinity, r.rh(48)),
            ),
            child: const Text('Save address'),
          ),
        ],
      ),
    );
  }
}

class _WishlistCard extends StatelessWidget {
  const _WishlistCard({
    required this.item,
    required this.onRemove,
    required this.onOpen,
  });

  final WishlistItem item;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(r.radiusLg),
        child: Ink(
          padding: EdgeInsets.all(r.rw(12)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              HomeCardImage(
                width: r.rw(56),
                height: r.rw(56),
                imageColor: item.imageColor,
                placeholderIcon: item.placeholderIcon,
                imageUrl: item.imageUrl,
                borderRadius: BorderRadius.circular(r.radiusMd),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(13),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    VGapPx(4),
                    Text(
                      '${item.storeName} · ${OrdersFormatters.inr(item.price)}',
                      style: GoogleFonts.inter(
                        fontSize: r.sp(11),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onRemove,
                icon: Icon(
                  LucideIcons.heartOff,
                  size: r.sp(18),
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
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              0,
              r.rw(16),
              r.rh(12),
            ),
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
