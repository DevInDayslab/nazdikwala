import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_url_resolver.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../application/growth_ads_provider.dart';
import '../domain/growth_ads.dart';
import 'banner/banner_app_preview.dart';

class AdCampaignDetailScreen extends ConsumerWidget {
  const AdCampaignDetailScreen({super.key, required this.campaignId});

  final String campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;
    final analytics = ref.watch(campaignAnalyticsProvider(campaignId));

    final campaign = ref
        .watch(growthAdsProvider)
        .asData
        ?.value
        .campaigns
        .where((item) => item.id == campaignId)
        .firstOrNull;
    final picture = campaign?.adType == AdPromotionType.banner
        ? ApiUrlResolver.resolve(campaign?.imageUrl)
        : null;

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(
          'Campaign Analytics',
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
      ),
      body: analytics.when(
        data: (data) => SingleChildScrollView(
          padding: r.screenInsets(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (picture != null) ...[
                BannerAppPreview(
                  color: Color(
                    int.parse(
                      (campaign?.bannerColor ?? '#1A1F3D').replaceFirst(
                        '#',
                        'FF',
                      ),
                      radix: 16,
                    ),
                  ),
                  banner: BannerPicture(source: picture),
                ),
                VGapPx(16),
              ],
              _MetricTile(label: 'Impressions', value: '${data.impressions}'),
              _MetricTile(label: 'Clicks', value: '${data.clicks}'),
              _MetricTile(
                label: 'CTR',
                value: '${(data.ctr * 100).toStringAsFixed(1)}%',
              ),
              _MetricTile(
                label: 'Amount spent',
                value: '₹${(data.spentMinor / 100).toStringAsFixed(0)}',
              ),
              _MetricTile(
                label: 'Remaining budget',
                value:
                    '₹${(data.remainingBudgetMinor / 100).toStringAsFixed(0)}',
              ),
              VGapPx(24),
              if (data.status == 'ACTIVE')
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _runAction(
                          context,
                          ref,
                          campaignId: campaignId,
                          success: 'Campaign paused',
                          action: () => ref
                              .read(growthAdsRepositoryProvider)
                              .pauseCampaign(campaignId),
                        ),
                        icon: Icon(LucideIcons.pause, size: r.sp(16)),
                        label: const Text('Pause'),
                      ),
                    ),
                    HGapPx(12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _runAction(
                          context,
                          ref,
                          campaignId: campaignId,
                          success: 'Campaign resumed',
                          action: () => ref
                              .read(growthAdsRepositoryProvider)
                              .resumeCampaign(campaignId),
                        ),
                        icon: Icon(LucideIcons.play, size: r.sp(16)),
                        label: const Text('Resume'),
                      ),
                    ),
                  ],
                )
              else if (data.status == 'PAUSED')
                FilledButton.icon(
                  onPressed: () => _runAction(
                    context,
                    ref,
                    campaignId: campaignId,
                    success: 'Campaign resumed',
                    action: () => ref
                        .read(growthAdsRepositoryProvider)
                        .resumeCampaign(campaignId),
                  ),
                  icon: Icon(LucideIcons.play, size: r.sp(16)),
                  label: const Text('Resume'),
                )
              else if (data.status == 'PENDING')
                Text(
                  'Waiting for admin approval before this campaign can run.',
                  style: GoogleFonts.inter(color: AppColors.textSecondary),
                )
              else if (data.status == 'REJECTED')
                Text(
                  'This campaign was rejected and will not be served.',
                  style: GoogleFonts.inter(color: AppColors.textSecondary),
                ),
            ],
          ),
        ),
        skipLoadingOnReload: true,
        loading: () => const SkeletonListBody(showAvatar: false),
        error: (error, _) => Center(
          child: Padding(
            padding: r.screenInsets(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Failed to load analytics',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontWeight: FontWeight.w700),
                ),
                VGapPx(8),
                Text('$error', textAlign: TextAlign.center),
                VGapPx(16),
                FilledButton(
                  onPressed: () =>
                      ref.invalidate(campaignAnalyticsProvider(campaignId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _runAction(
  BuildContext context,
  WidgetRef ref, {
  required String campaignId,
  required Future<void> Function() action,
  required String success,
}) async {
  try {
    await action();
    ref.invalidate(campaignAnalyticsProvider(campaignId));
    ref.invalidate(growthAdsProvider);
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(success)));
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.toString())));
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(bottom: r.rh(12)),
      child: Container(
        padding: EdgeInsets.all(r.rw(16)),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(r.rw(16)),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: r.sp(14),
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Text(
              value,
              style: GoogleFonts.inter(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
