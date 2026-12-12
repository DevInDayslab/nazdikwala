import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/payments/razorpay_checkout.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../application/growth_ads_provider.dart';
import '../domain/growth_ads.dart';
import 'ad_campaign_create_screen.dart';
import 'ad_campaign_detail_screen.dart';

class GrowthAdsScreen extends ConsumerWidget {
  const GrowthAdsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final snapshot = ref.watch(growthAdsProvider);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  r.rw(8),
                  r.rh(4),
                  r.rw(16),
                  r.rh(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('growth_ads_back'),
                      onPressed: () => _handleBack(context),
                      icon: Icon(
                        LucideIcons.arrowLeft,
                        size: r.sp(22),
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'Growth & Ads',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(18),
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: r.rw(48)),
                  ],
                ),
              ),
              Expanded(
                child: snapshot.when(
                  skipLoadingOnReload: true,
                  data: (data) => _GrowthAdsBody(data: data),
                  loading: () => const SkeletonListBody(),
                  error: (error, _) => Center(
                    child: Padding(
                      padding: EdgeInsets.all(r.rw(24)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Could not load campaigns',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              fontSize: r.sp(16),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          VGapPx(8),
                          Text(
                            '$error',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.inter(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          VGapPx(16),
                          FilledButton(
                            onPressed: () => ref.invalidate(growthAdsProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GrowthAdsBody extends StatelessWidget {
  const _GrowthAdsBody({required this.data});

  final GrowthAdsSnapshot data;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SingleChildScrollView(
      padding: r.screenInsets(top: r.rh(8), bottom: r.rh(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _AdWalletCard(),
          VGapPx(28),
          _SectionLabel('LAUNCH NEW CAMPAIGN'),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: _CreateCampaignCard(
                  title: 'Promote Shop',
                  subtitle: 'Sponsored vendor placement',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AdCampaignCreateScreen(
                        initialType: AdPromotionType.vendor,
                      ),
                    ),
                  ),
                ),
              ),
              HGapPx(12),
              Expanded(
                child: _CreateCampaignCard(
                  title: 'Promote Product',
                  subtitle: 'Sponsored product placement',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AdCampaignCreateScreen(
                        initialType: AdPromotionType.product,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          VGapPx(12),
          Row(
            children: [
              Expanded(
                child: _CreateCampaignCard(
                  title: 'Category Boost',
                  subtitle: 'Pin your shop in a category',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AdCampaignCreateScreen(
                        initialType: AdPromotionType.category,
                      ),
                    ),
                  ),
                ),
              ),
              HGapPx(12),
              Expanded(
                child: _CreateCampaignCard(
                  title: 'Job Boost',
                  subtitle: 'Pin a listing in Jobs Near You',
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AdCampaignCreateScreen(
                        initialType: AdPromotionType.job,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          VGapPx(28),
          _SectionLabel('CAMPAIGN PERFORMANCE'),
          VGapPx(12),
          _PerformanceCard(metrics: data.performance),
          VGapPx(28),
          _SectionLabel('YOUR CAMPAIGNS'),
          VGapPx(12),
          if (data.campaigns.isEmpty)
            Text(
              'No campaigns yet. Create one to start promoting.',
              style: GoogleFonts.inter(color: AppColors.textSecondary),
            ),
          for (var i = 0; i < data.campaigns.length; i++) ...[
            if (i > 0) VGapPx(12),
            _CampaignCard(
              campaign: data.campaigns[i],
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => AdCampaignDetailScreen(
                    campaignId: data.campaigns[i].id,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Text(
      text,
      style: GoogleFonts.inter(
        fontSize: r.sp(11),
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _CreateCampaignCard extends StatelessWidget {
  const _CreateCampaignCard({
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.megaphone, color: AppColors.brandOrange),
              VGapPx(10),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w700,
                ),
              ),
              VGapPx(4),
              Text(
                subtitle,
                style: GoogleFonts.inter(
                  fontSize: r.sp(12),
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PerformanceCard extends StatelessWidget {
  const _PerformanceCard({required this.metrics});

  final List<CampaignPerformanceMetric> metrics;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: r.rw(8), vertical: r.rh(18)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(16)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0)
              Container(width: 1, height: r.rh(36), color: AppColors.border),
            Expanded(
              child: Column(
                children: [
                  Text(
                    metrics[i].valueLabel,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(20),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    metrics[i].label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({required this.campaign, this.onTap});

  final AdCampaign campaign;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isActive = campaign.status == AdCampaignStatus.active;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        key: Key('growth_ads_campaign_${campaign.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          padding: EdgeInsets.all(r.rw(16)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      campaign.title,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    campaign.status.label.toUpperCase(),
                    style: GoogleFonts.inter(
                      fontSize: r.sp(10),
                      fontWeight: FontWeight.w700,
                      color: isActive
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              if (campaign.spendLabel != null) ...[
                VGapPx(8),
                Text(
                  campaign.spendLabel!,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AdWalletCard extends ConsumerStatefulWidget {
  const _AdWalletCard();

  @override
  ConsumerState<_AdWalletCard> createState() => _AdWalletCardState();
}

class _AdWalletCardState extends ConsumerState<_AdWalletCard> {
  var _busy = false;

  Future<void> _topUp(int rupees) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (!AppConfig.useApi) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ₹$rupees in demo mode')),
        );
        return;
      }
      final session = await ref
          .read(growthAdsRepositoryProvider)
          .createTopUp(rupees * 100);
      if (session.captured) {
        ref.invalidate(adWalletProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Added ₹$rupees to your Ad Wallet')),
        );
        return;
      }
      final vendor = ref.read(vendorProfileProvider).asData?.value;
      final result = await RazorpayCheckout().open(
        keyId: session.keyId,
        amountMinor: session.amountMinor,
        orderId: session.razorpayOrderId,
        name: 'Gloxal Ad Wallet',
        contact: vendor?.phone,
        customerName: vendor?.name,
      );
      Object? lastError;
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          await ref.read(growthAdsRepositoryProvider).verifyTopUp(
                razorpayOrderId: result.orderId.isEmpty
                    ? session.razorpayOrderId
                    : result.orderId,
                razorpayPaymentId: result.paymentId,
                razorpaySignature: result.signature,
              );
          lastError = null;
          break;
        } catch (error) {
          lastError = error;
          if (attempt == 2) break;
          await Future<void>.delayed(
            Duration(milliseconds: 400 * (attempt + 1)),
          );
        }
      }
      if (lastError != null) throw lastError;
      ref.invalidate(adWalletProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Added ₹$rupees to your Ad Wallet')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final wallet = ref.watch(adWalletProvider);

    return Container(
      key: const Key('ad_wallet_card'),
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: wallet.when(
        loading: () => SkeletonPulse(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBar(height: r.rh(11), width: r.rw(80), radius: 4),
              SizedBox(height: r.rh(8)),
              SkeletonBar(height: r.rh(28), width: r.rw(100), radius: 4),
            ],
          ),
        ),
        error: (error, _) => Text('Could not load Ad Wallet: $error'),
        data: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'AD WALLET',
              style: GoogleFonts.inter(
                fontSize: r.sp(11),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.textMuted,
              ),
            ),
            VGapPx(6),
            Text(
              '₹${data.balanceRupees}',
              style: GoogleFonts.inter(
                fontSize: r.sp(28),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(4),
            Text(
              'Clicks are charged from this balance. Ads pause when it runs out.',
              style: GoogleFonts.inter(
                fontSize: r.sp(12),
                color: AppColors.textSecondary,
              ),
            ),
            // Ad credits are a digital good paid via Razorpay; on iOS App Store
            // guideline 3.1.1 requires In-App Purchase, so no top-up on iOS.
            if (defaultTargetPlatform != TargetPlatform.iOS) ...[
              VGapPx(12),
              Row(
                children: [
                  for (final amount in [100, 200, 500]) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy ? null : () => _topUp(amount),
                        child: Text('₹$amount'),
                      ),
                    ),
                    if (amount != 500) HGapPx(8),
                  ],
                ],
              ),
            ],
            if (data.transactions.isNotEmpty) ...[
              VGapPx(12),
              for (final txn in data.transactions.take(5))
                Padding(
                  padding: EdgeInsets.only(bottom: r.rh(6)),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          txn.description,
                          style: GoogleFonts.inter(fontSize: r.sp(12)),
                        ),
                      ),
                      Text(
                        '${txn.isCredit ? '+' : '-'}₹${txn.amountRupees}',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          color: txn.isCredit
                              ? AppColors.success
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
