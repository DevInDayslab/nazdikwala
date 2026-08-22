import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../domain/growth_ads.dart';

class GrowthAdsScreen extends StatelessWidget {
  const GrowthAdsScreen({
    super.key,
    this.snapshot = GrowthAdsPreviewData.snapshot,
    this.onBack,
    this.onTopUp,
    this.onProductTap,
    this.onCampaignTap,
  });

  final GrowthAdsSnapshot snapshot;
  final VoidCallback? onBack;
  final VoidCallback? onTopUp;
  final ValueChanged<AdProductOffer>? onProductTap;
  final ValueChanged<AdCampaign>? onCampaignTap;

  void _handleBack(BuildContext context) {
    if (onBack != null) {
      onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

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
                child: SingleChildScrollView(
                  padding: r.screenInsets(top: r.rh(8), bottom: r.rh(28)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _AdWalletCard(
                        balanceLabel: snapshot.wallet.balanceLabel,
                        onTopUp: onTopUp,
                      ),
                      VGapPx(28),
                      _SectionLabel('LAUNCH NEW CAMPAIGN'),
                      VGapPx(12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (
                            var i = 0;
                            i < snapshot.products.length;
                            i++
                          ) ...[
                            if (i > 0) HGapPx(12),
                            Expanded(
                              child: _AdProductCard(
                                product: snapshot.products[i],
                                onTap: onProductTap == null
                                    ? null
                                    : () => onProductTap!(snapshot.products[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                      VGapPx(28),
                      _SectionLabel('CAMPAIGN PERFORMANCE'),
                      VGapPx(12),
                      _PerformanceCard(metrics: snapshot.performance),
                      VGapPx(28),
                      _SectionLabel('ACTIVE CAMPAIGNS'),
                      VGapPx(12),
                      for (var i = 0; i < snapshot.campaigns.length; i++) ...[
                        if (i > 0) VGapPx(12),
                        _CampaignCard(
                          campaign: snapshot.campaigns[i],
                          onTap: onCampaignTap == null
                              ? null
                              : () => onCampaignTap!(snapshot.campaigns[i]),
                        ),
                      ],
                    ],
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

class _AdWalletCard extends StatelessWidget {
  const _AdWalletCard({required this.balanceLabel, this.onTopUp});

  final String balanceLabel;
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Container(
      padding: EdgeInsets.fromLTRB(r.rw(18), r.rh(18), r.rw(14), r.rh(18)),
      decoration: BoxDecoration(
        color: AppColors.vendorDark,
        borderRadius: BorderRadius.circular(r.rw(18)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AD WALLET BALANCE',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: AppColors.vendorDarkTextMuted,
                  ),
                ),
                VGapPx(8),
                Text(
                  balanceLabel,
                  key: const Key('growth_ads_wallet_balance'),
                  style: GoogleFonts.inter(
                    fontSize: r.sp(32),
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.brandOrange,
            borderRadius: BorderRadius.circular(r.rw(12)),
            child: InkWell(
              key: const Key('growth_ads_top_up'),
              onTap: onTopUp,
              borderRadius: BorderRadius.circular(r.rw(12)),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(14),
                  vertical: r.rh(12),
                ),
                child: Text(
                  '+ Top Up',
                  style: GoogleFonts.inter(
                    fontSize: r.sp(13),
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdProductCard extends StatelessWidget {
  const _AdProductCard({required this.product, this.onTap});

  final AdProductOffer product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final isHighIntent = product.intent == AdProductIntent.highIntent;
    final tagBg = isHighIntent ? AppColors.pendingBg : const Color(0xFFEEF0FF);
    final tagFg = isHighIntent
        ? AppColors.brandOrange
        : const Color(0xFF5B647E);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        key: Key('growth_ads_product_${product.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          padding: EdgeInsets.fromLTRB(r.rw(14), r.rh(14), r.rw(14), r.rh(16)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: r.rw(8),
                  vertical: r.rh(4),
                ),
                decoration: BoxDecoration(
                  color: tagBg,
                  borderRadius: BorderRadius.circular(r.rw(6)),
                ),
                child: Text(
                  product.tagLabel,
                  style: GoogleFonts.inter(
                    fontSize: r.sp(9),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: tagFg,
                  ),
                ),
              ),
              VGapPx(12),
              Text(
                product.title,
                style: GoogleFonts.inter(
                  fontSize: r.sp(15),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.25,
                ),
              ),
              VGapPx(6),
              Text(
                product.priceLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: r.rw(8),
            offset: Offset(0, r.rh(2)),
          ),
        ],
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
                      color: AppColors.textPrimary,
                      height: 1.1,
                    ),
                  ),
                  VGapPx(6),
                  Text(
                    metrics[i].label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: r.sp(11),
                      fontWeight: FontWeight.w500,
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
    final statusLabel = isActive ? 'ACTIVE' : 'COMPLETED';
    final statusBg = isActive ? AppColors.successBg : const Color(0xFFF3F4F6);
    final statusFg = isActive ? AppColors.success : AppColors.textSecondary;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(r.rw(16)),
      child: InkWell(
        key: Key('growth_ads_campaign_${campaign.id}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(r.rw(16)),
        child: Container(
          padding: EdgeInsets.fromLTRB(r.rw(16), r.rh(16), r.rw(16), r.rh(16)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(r.rw(16)),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: r.rw(8),
                offset: Offset(0, r.rh(2)),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      campaign.title,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(15),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                  ),
                  HGapPx(10),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(10),
                      vertical: r.rh(5),
                    ),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(r.rw(8)),
                    ),
                    child: Text(
                      statusLabel,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(10),
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: statusFg,
                      ),
                    ),
                  ),
                ],
              ),
              VGapPx(8),
              Text(
                campaign.metricsLabel,
                style: GoogleFonts.inter(
                  fontSize: r.sp(13),
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              if (isActive &&
                  campaign.progress != null &&
                  campaign.dayProgressLabel != null &&
                  campaign.spendLabel != null) ...[
                VGapPx(14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(r.rw(4)),
                  child: LinearProgressIndicator(
                    value: campaign.progress!.clamp(0.0, 1.0),
                    minHeight: r.rh(6),
                    backgroundColor: const Color(0xFFE8EAF0),
                    color: AppColors.brandOrange,
                  ),
                ),
                VGapPx(10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        campaign.dayProgressLabel!,
                        style: GoogleFonts.inter(
                          fontSize: r.sp(12),
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Text(
                      campaign.spendLabel!,
                      style: GoogleFonts.inter(
                        fontSize: r.sp(12),
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
