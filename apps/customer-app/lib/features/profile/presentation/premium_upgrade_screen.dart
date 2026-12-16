import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart' show ProductDetails;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/platform_features.dart';
import '../../../core/config/app_config.dart';
import '../../../core/legal/legal_document_screen.dart';
import '../../../core/payments/apple_iap.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/profile_provider.dart';
import '../data/profile_models.dart';
import 'widgets/profile_widgets.dart';

class PremiumUpgradeScreen extends ConsumerStatefulWidget {
  const PremiumUpgradeScreen({super.key});

  @override
  ConsumerState<PremiumUpgradeScreen> createState() =>
      _PremiumUpgradeScreenState();
}

class _PremiumUpgradeScreenState extends ConsumerState<PremiumUpgradeScreen> {
  var _busy = false;
  var _justPurchased = false;
  var _method = _PremiumPayMethod.razorpay;
  final _apple = AppleIap();
  ProductDetails? _appleProduct;
  var _appleProductLoading = false;

  @override
  void initState() {
    super.initState();
    if (isIosStore) _loadAppleProduct();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(profileProvider.notifier).refreshSubscription();
      ref.read(profileProvider.notifier).refreshWallet();
    });
  }

  Future<void> _loadAppleProduct() async {
    setState(() => _appleProductLoading = true);
    ProductDetails? product;
    try {
      product = await _apple.loadProduct();
    } catch (_) {
      product = null;
    }
    if (!mounted) return;
    setState(() {
      _appleProduct = product;
      _appleProductLoading = false;
    });
  }

  Future<void> _buyWithApple() async {
    if (_busy) return;
    final product = _appleProduct;
    if (product == null) {
      _loadAppleProduct();
      _toast(
        'Premium isn\'t available to buy right now. Please try again in a little while.',
      );
      return;
    }
    await _runApple(() => _apple.buy(product));
  }

  Future<void> _restoreApple() async {
    if (_busy) return;
    await _runApple(_apple.restore, restoring: true);
  }

  Future<void> _runApple(
    Future<AppleIapReceipt?> Function() action, {
    bool restoring = false,
  }) async {
    setState(() => _busy = true);
    try {
      final receipt = await action();
      if (receipt == null) {
        _toast('No earlier Premium purchase was found for this Apple ID.');
        if (mounted) setState(() => _busy = false);
        return;
      }
      await ref
          .read(profileProvider.notifier)
          .confirmApplePremium(receipt.transactionId);
      await receipt.finish();
      _markPurchased();
    } on AppleIapCancelled {
      if (mounted) setState(() => _busy = false);
    } catch (error) {
      _toast(_premiumError(error));
      if (mounted) setState(() => _busy = false);
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _manageApple() async {
    final opened = await launchUrl(
      Uri.parse('https://apps.apple.com/account/subscriptions'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) {
      _toast('Open Settings > Apple ID > Subscriptions to manage it.');
    }
  }

  Future<void> _cancelPremium() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Premium?'),
        content: const Text(
          'Cancelling ends Premium access immediately. Wallet-paid months are not refunded.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep Premium'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Cancel plan',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await ref.read(profileProvider.notifier).cancelPremiumSubscription();
      if (!mounted) return;
      setState(() => _justPurchased = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Premium cancelled')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_premiumError(error))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmUpgrade() async {
    if (_busy) return;
    final profile = ref.read(profileProvider);
    if (isIosStore) {
      await _buyWithApple();
      return;
    }
    final canAffordWallet = profile.walletBalance >= profile.premiumPriceRupees;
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
      ref.read(profileProvider.notifier).upgradeToPremium(provider: 'WALLET');
      _markPurchased();
      return;
    }

    setState(() => _busy = true);
    try {
      await ref.read(profileProvider.notifier).payPremiumWithWallet();
      _markPurchased();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_premiumError(error))));
      setState(() => _busy = false);
    }
  }

  Future<void> _upgradePremium() async {
    if (_busy) return;
    if (!AppConfig.useApi) {
      ref.read(profileProvider.notifier).upgradeToPremium();
      _markPurchased();
      return;
    }

    setState(() => _busy = true);
    try {
      final session = await ref
          .read(profileProvider.notifier)
          .startPremiumCheckout();
      if (session.alreadyActive) {
        await ref.read(profileProvider.notifier).applyPremiumFromServer();
        _markPurchased();
        return;
      }

      final profile = ref.read(profileProvider);
      final onboarding = ref.read(onboardingProvider);
      final paid = await RazorpayCheckout().open(
        keyId: session.keyId,
        amountMinor: session.amountMinor,
        subscriptionId: session.razorpaySubscriptionId,
        name: 'Gloxal Premium',
        contact: profile.phone.isNotEmpty
            ? profile.phone
            : onboarding.phoneNumber,
        email: profile.email,
        customerName: profile.name.isNotEmpty
            ? profile.name
            : onboarding.fullName,
      );
      await ref
          .read(profileProvider.notifier)
          .confirmPremiumCheckout(
            razorpaySubscriptionId: session.razorpaySubscriptionId,
            razorpayPaymentId: paid.paymentId,
            razorpaySignature: paid.signature,
          );
      _markPurchased();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_premiumError(error))));
      setState(() => _busy = false);
    }
  }

  void _markPurchased() {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _justPurchased = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider);
    final isPremium = ref.watch(isPremiumProvider);
    final r = context.r;
    final priceRupees = profile.premiumPriceRupees;
    final canAffordWallet = profile.walletBalance >= priceRupees;

    // Reachable on iOS only by a direct link; never offer a purchase there.
    if (!canBuyPremium && !isPremium) {
      return const ProfileSubScreenScaffold(
        title: 'Premium',
        child: ProfileEmptyState(title: 'Premium is not available yet'),
      );
    }

    return ProfileSubScreenScaffold(
      title: isPremium ? 'Your Premium' : 'Go Premium',
      child: isPremium
          ? _MemberBody(
              profile: profile,
              justPurchased: _justPurchased,
              busy: _busy,
              onCancel: profile.premiumIsApple ? _manageApple : _cancelPremium,
              onExplore: () => context.go(AppRoutes.home),
              onHelp: () => context.push(AppRoutes.profileHelp),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: r.screenPadding.copyWith(
                      top: r.rh(4),
                      bottom: r.rh(16),
                    ),
                    children: [
                      _PremiumHeroCard(
                        headline: 'More nearby. More possibilities.',
                        priceRupees: priceRupees,
                        tagline: 'One plan. Four powerful benefits.',
                      ),
                      VGapPx(18),
                      const _PremiumSectionTitle('Your Premium benefits'),
                      VGapPx(10),
                      _GroupedCard(
                        children: [
                          for (var i = 0; i < _premiumBenefits.length; i++)
                            _BenefitRow(
                              benefit: _premiumBenefits[i],
                              showDivider: i < _premiumBenefits.length - 1,
                            ),
                        ],
                      ),
                      VGapPx(18),
                      if (isIosStore)
                        _AppleSubscriptionNote(
                          priceLabel: _appleProduct?.price ?? '₹$priceRupees',
                          loading: _appleProductLoading,
                          onRestore: _busy ? null : _restoreApple,
                          onTerms: () => LegalDocumentScreen.open(
                            context,
                            LegalDocument.terms,
                          ),
                          onPrivacy: () => LegalDocumentScreen.open(
                            context,
                            LegalDocument.privacy,
                          ),
                        )
                      else ...[
                        const _PremiumSectionTitle('Payment method'),
                        VGapPx(10),
                        _PremiumPayMethodCard(
                          selected: _method == _PremiumPayMethod.razorpay,
                          icon: LucideIcons.creditCard,
                          title: 'Pay with Razorpay',
                          subtitle: 'UPI, cards & netbanking',
                          caption: 'Auto-renews monthly',
                          onTap: _busy
                              ? null
                              : () => setState(
                                  () => _method = _PremiumPayMethod.razorpay,
                                ),
                        ),
                        VGapPx(10),
                        _PremiumPayMethodCard(
                          selected: _method == _PremiumPayMethod.wallet,
                          icon: LucideIcons.wallet,
                          title: 'Pay with Wallet',
                          subtitle: canAffordWallet
                              ? '₹${profile.walletBalance} available'
                              : '₹${profile.walletBalance} available · ₹${priceRupees - profile.walletBalance} more needed',
                          caption: 'One month · No auto-renew',
                          actionLabel: canAffordWallet ? null : 'Add money',
                          onAction: canAffordWallet
                              ? null
                              : () => context.push(AppRoutes.profileWallet),
                          onTap: _busy || !canAffordWallet
                              ? null
                              : () => setState(
                                  () => _method = _PremiumPayMethod.wallet,
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
                _CheckoutBar(
                  priceRupees: priceRupees,
                  priceText: isIosStore ? _appleProduct?.price : null,
                  renewalText: isIosStore
                      ? 'Auto-renews monthly until cancelled'
                      : null,
                  autoRenews:
                      isIosStore || _method == _PremiumPayMethod.razorpay,
                  busy: _busy || (isIosStore && _appleProductLoading),
                  ctaLabel: isIosStore
                      ? (_busy
                            ? 'Contacting App Store…'
                            : _appleProduct == null
                            ? 'Subscribe'
                            : 'Subscribe · ${_appleProduct!.price}/month')
                      : _busy
                      ? (_method == _PremiumPayMethod.wallet
                            ? 'Paying…'
                            : 'Opening Razorpay…')
                      : _method == _PremiumPayMethod.wallet && !canAffordWallet
                      ? 'Add money'
                      : _method == _PremiumPayMethod.wallet
                      ? 'Pay ₹$priceRupees from wallet'
                      : 'Pay ₹$priceRupees with Razorpay',
                  onPressed: _busy ? null : _confirmUpgrade,
                ),
              ],
            ),
    );
  }
}

class _MemberBody extends StatelessWidget {
  const _MemberBody({
    required this.profile,
    required this.justPurchased,
    required this.busy,
    required this.onCancel,
    required this.onExplore,
    required this.onHelp,
  });

  final ProfileState profile;
  final bool justPurchased;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onExplore;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final priceRupees = profile.premiumPriceRupees;
    final started = profile.premiumStartsAt;
    final expiry = profile.premiumExpiresAt;
    final autoRenews = profile.premiumAutoRenews;
    final walletPaid = profile.premiumIsWallet;
    final applePaid = profile.premiumIsApple;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: r.screenPadding.copyWith(top: r.rh(4), bottom: r.rh(28)),
      children: [
        if (justPurchased) ...[
          _SuccessBanner(amountRupees: priceRupees),
          VGapPx(12),
        ],
        _PremiumHeroCard(
          headline: "You're a Premium member",
          priceRupees: priceRupees,
          tagline: 'More discovery. Smarter shopping.',
          isActive: true,
        ),
        VGapPx(18),
        const _PremiumSectionTitle('Plan details'),
        VGapPx(10),
        _GroupedCard(
          children: [
            _PlanDetailRow(
              icon: LucideIcons.calendar,
              label: 'Started on',
              value: started == null ? '—' : _premiumDate(started),
            ),
            const _CardDivider(),
            _PlanDetailRow(
              icon: LucideIcons.calendarCheck,
              label: 'Current plan expires',
              value: expiry == null ? '—' : _premiumDate(expiry),
              emphasize: true,
            ),
            const _CardDivider(),
            _PlanDetailRow(
              icon: LucideIcons.refreshCw,
              label: 'Next renewal',
              value: autoRenews && expiry != null
                  ? '₹$priceRupees on ${_premiumDate(expiry)}'
                  : 'Does not auto-renew',
            ),
            const _CardDivider(),
            _PlanDetailRow(
              icon: walletPaid ? LucideIcons.wallet : LucideIcons.creditCard,
              label: walletPaid
                  ? 'Wallet · No auto-renew'
                  : applePaid
                  ? 'App Store · Auto-renew on'
                  : 'Razorpay · Auto-renew on',
              value: '',
              subtitle: walletPaid
                  ? 'This month was paid from your wallet.'
                  : applePaid
                  ? 'Billed to your Apple ID. Manage it in your Apple subscriptions.'
                  : 'Your plan renews monthly unless cancelled.',
              stacked: true,
            ),
          ],
        ),
        VGapPx(18),
        const _PremiumSectionTitle('Your unlocked benefits'),
        VGapPx(10),
        _GroupedCard(
          children: [
            for (var i = 0; i < _premiumBenefits.length; i++)
              _BenefitRow(
                benefit: _premiumBenefits[i],
                unlocked: true,
                showDivider: i < _premiumBenefits.length - 1,
              ),
          ],
        ),
        VGapPx(18),
        const _PremiumSectionTitle('Subscription settings'),
        VGapPx(10),
        _GroupedCard(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: busy ? null : onCancel,
                borderRadius: BorderRadius.circular(r.radiusLg),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: r.rw(14),
                    vertical: r.rh(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: r.rw(36),
                        height: r.rw(36),
                        decoration: BoxDecoration(
                          color: AppColors.searchChipBg,
                          borderRadius: BorderRadius.circular(r.radiusSm),
                        ),
                        child: Icon(
                          LucideIcons.settings,
                          size: r.sp(16),
                          color: AppColors.homeNavActive,
                        ),
                      ),
                      HGapPx(12),
                      Expanded(
                        child: Text(
                          applePaid
                              ? 'Manage in App Store'
                              : busy
                              ? 'Cancelling…'
                              : 'Cancel subscription',
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(14),
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        LucideIcons.chevronRight,
                        size: r.sp(16),
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        VGapPx(8),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
          child: Text(
            applePaid
                ? 'Cancel in your Apple subscriptions. You keep Premium until the paid period ends.'
                : 'Cancelling ends Premium access immediately.',
            style: GoogleFonts.figtree(
              fontSize: r.sp(12),
              color: AppColors.textMuted,
              height: 1.4,
            ),
          ),
        ),
        VGapPx(24),
        SizedBox(
          width: double.infinity,
          height: r.buttonHeight,
          child: FilledButton(
            onPressed: onExplore,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.brandOrange,
              foregroundColor: Colors.white,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Explore Premium benefits',
              style: GoogleFonts.figtree(
                fontSize: r.sp(15),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        VGapPx(12),
        Center(
          child: TextButton(
            onPressed: onHelp,
            child: Text(
              'Need help? Contact support',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PremiumHeroCard extends StatelessWidget {
  const _PremiumHeroCard({
    required this.headline,
    required this.priceRupees,
    required this.tagline,
    this.isActive = false,
  });

  final String headline;
  final int priceRupees;
  final String tagline;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(r.radiusXl),
        border: Border.all(
          color: AppColors.brandOrange.withValues(alpha: 0.12),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: r.rw(-28),
            top: r.rh(-36),
            child: Container(
              width: r.rw(120),
              height: r.rw(120),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.brandOrange.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              r.rw(16),
              r.rh(16),
              r.rw(16),
              r.rh(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: r.rw(32),
                      height: r.rw(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(r.radiusSm),
                      ),
                      child: Icon(
                        LucideIcons.crown,
                        size: r.sp(16),
                        color: AppColors.brandOrange,
                      ),
                    ),
                    HGapPx(8),
                    Expanded(
                      child: Text(
                        'GLOXAL PREMIUM',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(11),
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.6,
                          color: AppColors.brandOrange,
                        ),
                      ),
                    ),
                    if (isActive)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(8),
                          vertical: r.rh(4),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(r.rw(999)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: r.rw(6),
                              height: r.rw(6),
                              decoration: const BoxDecoration(
                                color: AppColors.success,
                                shape: BoxShape.circle,
                              ),
                            ),
                            HGapPx(6),
                            Text(
                              'Active',
                              style: GoogleFonts.figtree(
                                fontSize: r.sp(11),
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                VGapPx(14),
                Text(
                  headline,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(22),
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.2,
                  ),
                ),
                VGapPx(10),
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '₹$priceRupees',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(28),
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          height: 1,
                        ),
                      ),
                      TextSpan(
                        text: '  / month',
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                VGapPx(6),
                Text(
                  tagline,
                  style: GoogleFonts.figtree(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                    height: 1.4,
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

class _SuccessBanner extends StatelessWidget {
  const _SuccessBanner({required this.amountRupees});

  final int amountRupees;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(14), vertical: r.rh(12)),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.circleCheck,
            size: r.sp(18),
            color: AppColors.success,
          ),
          HGapPx(10),
          Expanded(
            child: Text(
              'Payment successful · ₹$amountRupees paid',
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumSectionTitle extends StatelessWidget {
  const _PremiumSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Text(
      title,
      style: GoogleFonts.figtree(
        fontSize: r.sp(15),
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        height: 1.2,
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
      ),
      child: Column(children: children),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Divider(
      height: 1,
      indent: r.rw(42),
      color: AppColors.border.withValues(alpha: 0.7),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.benefit,
    this.unlocked = false,
    this.showDivider = false,
  });

  final _PremiumBenefit benefit;
  final bool unlocked;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(14), r.rh(14)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: r.rw(40),
                height: r.rw(40),
                decoration: BoxDecoration(
                  color: AppColors.searchChipBg,
                  borderRadius: BorderRadius.circular(r.radiusMd),
                ),
                child: Icon(
                  benefit.icon,
                  size: r.sp(18),
                  color: AppColors.homeNavActive,
                ),
              ),
              HGapPx(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      benefit.title,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(14),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    VGapPx(3),
                    Text(
                      unlocked ? benefit.unlockedSubtitle : benefit.subtitle,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w400,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (!unlocked && benefit.badge != null) ...[
                      VGapPx(8),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: r.rw(8),
                          vertical: r.rh(4),
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.searchChipBg,
                          borderRadius: BorderRadius.circular(r.rw(8)),
                        ),
                        child: Text(
                          benefit.badge!,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(11),
                            fontWeight: FontWeight.w600,
                            color: AppColors.homeNavActive,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (unlocked) ...[
                HGapPx(8),
                Icon(
                  LucideIcons.circleCheck,
                  size: r.sp(18),
                  color: AppColors.success,
                ),
              ],
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: r.rw(66),
            color: AppColors.border.withValues(alpha: 0.7),
          ),
      ],
    );
  }
}

class _PlanDetailRow extends StatelessWidget {
  const _PlanDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.subtitle,
    this.emphasize = false,
    this.stacked = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;
  final bool emphasize;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(12), r.rw(14), r.rh(12)),
      child: Row(
        crossAxisAlignment: stacked
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Icon(icon, size: r.sp(16), color: AppColors.homeNavActive),
          HGapPx(12),
          Expanded(
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.figtree(
                          fontSize: r.sp(13),
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (subtitle != null) ...[
                        VGapPx(2),
                        Text(
                          subtitle!,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(12),
                            color: AppColors.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  )
                : Text(
                    label,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
          ),
          if (value.isNotEmpty)
            Text(
              value,
              style: GoogleFonts.figtree(
                fontSize: r.sp(13),
                fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({
    required this.priceRupees,
    required this.autoRenews,
    required this.busy,
    required this.ctaLabel,
    required this.onPressed,
    this.priceText,
    this.renewalText,
  });

  final int priceRupees;
  final String? priceText;
  final String? renewalText;
  final bool autoRenews;
  final bool busy;
  final String ctaLabel;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border.withValues(alpha: 0.85)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(12), r.rw(16), r.rh(10)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    'Total today',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    priceText ?? '₹$priceRupees',
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(16),
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              VGapPx(12),
              SizedBox(
                width: double.infinity,
                height: r.buttonHeight,
                child: FilledButton(
                  onPressed: onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.brandOrange,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.brandOrange.withValues(
                      alpha: 0.55,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: busy
                      ? SizedBox(
                          width: r.sp(20),
                          height: r.sp(20),
                          child: const CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          ctaLabel,
                          style: GoogleFonts.figtree(
                            fontSize: r.sp(15),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              VGapPx(8),
              Text(
                renewalText ??
                    (autoRenews
                        ? 'Renews monthly at ₹$priceRupees'
                        : 'One month · Does not auto-renew'),
                style: GoogleFonts.figtree(
                  fontSize: r.sp(12),
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _PremiumPayMethod { razorpay, wallet }

class _PremiumPayMethodCard extends StatelessWidget {
  const _PremiumPayMethodCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.caption,
    this.actionLabel,
    this.onAction,
    this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final String? caption;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(r.radiusLg),
      child: Ink(
        padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(12), r.rh(14)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.radiusLg),
          border: Border.all(
            color: selected ? AppColors.homeNavActive : AppColors.border,
            width: selected ? 1.5 : 1,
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
                  color: selected ? AppColors.homeNavActive : AppColors.border,
                  width: 2,
                ),
              ),
              child: selected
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
            HGapPx(12),
            Icon(icon, color: AppColors.homeNavActive, size: r.sp(18)),
            HGapPx(10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(14),
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  VGapPx(2),
                  Text(
                    subtitle,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(12),
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                  if (caption != null) ...[
                    VGapPx(2),
                    Text(
                      caption!,
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(11),
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (actionLabel != null && onAction != null)
              GestureDetector(
                onTap: onAction,
                child: Padding(
                  padding: EdgeInsets.only(left: r.rw(8), top: r.rh(2)),
                  child: Text(
                    actionLabel!,
                    style: GoogleFonts.figtree(
                      fontSize: r.sp(13),
                      fontWeight: FontWeight.w700,
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PremiumBenefit {
  const _PremiumBenefit({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.unlockedSubtitle,
    this.badge,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String unlockedSubtitle;
  final String? badge;
}

const _premiumBenefits = [
  _PremiumBenefit(
    icon: LucideIcons.mapPin,
    title: 'Explore further',
    subtitle: 'Free covers 1 km. Go up to 25 km, or pick 5–50 km',
    unlockedSubtitle: 'Browse shops within your chosen radius',
    badge: 'Custom radius',
  ),
  _PremiumBenefit(
    icon: LucideIcons.search,
    title: 'Every shop nearby',
    subtitle: 'Search all shops in your chosen radius',
    unlockedSubtitle: 'All shops in your chosen radius',
    badge: 'No 10-shop limit',
  ),
  _PremiumBenefit(
    icon: LucideIcons.chartLine,
    title: 'Track price history',
    subtitle: 'See past prices and compare nearby sellers',
    unlockedSubtitle: 'See past prices and compare nearby sellers',
  ),
  _PremiumBenefit(
    icon: LucideIcons.heart,
    title: 'Save without limits',
    subtitle: 'Free saves 10 each of shops, products and events',
    unlockedSubtitle: 'Save any number of shops, products and events',
  ),
];

String _premiumDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = date.toLocal();
  return '${local.day} ${months[local.month - 1]} ${local.year}';
}

String _premiumError(Object error) {
  final message = error.toString().replaceFirst('Exception: ', '');
  if (message.contains('INSUFFICIENT_WALLET')) {
    return 'Wallet balance is too low for Premium';
  }
  return message;
}

/// iOS replacement for the payment-method picker: Apple is the only way to pay,
/// so show the renewal terms App Review requires, plus Restore Purchases.
class _AppleSubscriptionNote extends StatelessWidget {
  const _AppleSubscriptionNote({
    required this.priceLabel,
    required this.loading,
    required this.onRestore,
    required this.onTerms,
    required this.onPrivacy,
  });

  final String? priceLabel;
  final bool loading;
  final VoidCallback? onRestore;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final muted = GoogleFonts.figtree(
      fontSize: r.sp(12),
      color: AppColors.textMuted,
      height: 1.45,
    );
    final link = muted.copyWith(
      color: AppColors.homeNavActive,
      fontWeight: FontWeight.w600,
      decoration: TextDecoration.underline,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _PremiumSectionTitle('Subscription'),
        VGapPx(10),
        _GroupedCard(
          children: [
            _PlanDetailRow(
              icon: LucideIcons.refreshCw,
              label: 'Gloxal Premium · Monthly',
              value: loading ? '…' : (priceLabel ?? '—'),
              subtitle: 'Renews every month until you cancel.',
              stacked: true,
            ),
          ],
        ),
        VGapPx(10),
        Text(
          'Payment is charged to your Apple ID at confirmation. The '
          'subscription renews automatically unless cancelled at least 24 hours '
          'before the end of the period. Manage or cancel it any time in '
          'Settings > Apple ID > Subscriptions.',
          style: muted,
        ),
        VGapPx(6),
        Wrap(
          spacing: r.rw(16),
          children: [
            GestureDetector(
              onTap: onTerms,
              child: Text('Terms of Use', style: link),
            ),
            GestureDetector(
              onTap: onPrivacy,
              child: Text('Privacy Policy', style: link),
            ),
          ],
        ),
        VGapPx(8),
        TextButton(
          onPressed: onRestore,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          child: Text(
            'Restore purchases',
            style: link.copyWith(fontSize: r.sp(13)),
          ),
        ),
      ],
    );
  }
}
