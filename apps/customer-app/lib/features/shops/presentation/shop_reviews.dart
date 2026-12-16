import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_back_button.dart';

/// One customer's rating of a shop. Only people with a completed order can
/// leave one.
class ShopReview {
  const ShopReview({
    required this.id,
    required this.rating,
    required this.reviewerName,
    required this.createdAt,
    this.comment,
  });

  factory ShopReview.fromJson(Map<String, dynamic> json) => ShopReview(
    id: json['id'] as String? ?? '',
    rating: (json['rating'] as num?)?.toInt() ?? 0,
    reviewerName: json['reviewerName'] as String? ?? 'Customer',
    comment: json['comment'] as String?,
    createdAt: DateTime.tryParse(json['createdAt'] as String? ?? ''),
  );

  final String id;
  final int rating;
  final String reviewerName;
  final String? comment;
  final DateTime? createdAt;
}

class ShopReviewsPage {
  const ShopReviewsPage({
    required this.average,
    required this.count,
    required this.breakdown,
    required this.reviews,
    this.nextCursor,
  });

  factory ShopReviewsPage.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? const {};
    final breakdown = summary['breakdown'] as Map<String, dynamic>? ?? const {};
    return ShopReviewsPage(
      average: (summary['average'] as num?)?.toDouble() ?? 0,
      count: (summary['count'] as num?)?.toInt() ?? 0,
      breakdown: {
        for (var star = 1; star <= 5; star++)
          star: (breakdown['$star'] as num?)?.toInt() ?? 0,
      },
      reviews: [
        for (final item in json['data'] as List<dynamic>? ?? const [])
          ShopReview.fromJson(item as Map<String, dynamic>),
      ],
      nextCursor: json['nextCursor'] as String?,
    );
  }

  final double average;
  final int count;
  final Map<int, int> breakdown;
  final List<ShopReview> reviews;
  final String? nextCursor;
}

Future<ShopReviewsPage> _fetch(
  ApiClient api,
  String shopId, {
  String? before,
  int limit = 20,
}) async {
  final body = await api.getJson(
    '/v1/vendors/$shopId/reviews',
    queryParameters: {'limit': limit, 'before': ?before},
  );
  return ShopReviewsPage.fromJson(body);
}

/// The newest few, for the shop page.
final shopReviewsPreviewProvider = FutureProvider.autoDispose
    .family<ShopReviewsPage, String>(
      (ref, shopId) => _fetch(ref.watch(apiClientProvider), shopId, limit: 2),
    );

/// The latest two written reviews and a link to all of them. Nothing is
/// drawn until the shop has at least one rating.
class ShopReviewsPreview extends ConsumerWidget {
  const ShopReviewsPreview({
    super.key,
    required this.shopId,
    required this.shopName,
  });

  final String shopId;
  final String shopName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without the API there are no reviews to fetch.
    if (!AppConfig.useApi) return const SizedBox.shrink();
    final page = ref.watch(shopReviewsPreviewProvider(shopId)).asData?.value;
    if (page == null || page.count == 0) return const SizedBox.shrink();
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(top: r.rw(12)),
      child: Column(
        children: [
          for (final review in page.reviews) ...[
            ReviewCard(review: review),
            VGapPx(10),
          ],
          if (page.count > page.reviews.length)
            TextButton(
              onPressed: () => openShopReviews(context, shopId, shopName),
              child: Text('See all ${page.count} ratings'),
            ),
        ],
      ),
    );
  }
}

void openShopReviews(BuildContext context, String shopId, String shopName) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ShopReviewsScreen(shopId: shopId, shopName: shopName),
    ),
  );
}

class ShopReviewsScreen extends ConsumerStatefulWidget {
  const ShopReviewsScreen({
    super.key,
    required this.shopId,
    required this.shopName,
  });

  final String shopId;
  final String shopName;

  @override
  ConsumerState<ShopReviewsScreen> createState() => _ShopReviewsScreenState();
}

class _ShopReviewsScreenState extends ConsumerState<ShopReviewsScreen> {
  ShopReviewsPage? _first;
  final _reviews = <ShopReview>[];
  String? _cursor;
  bool _loading = true;
  bool _more = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool next = false}) async {
    setState(() {
      _failed = false;
      if (next) {
        _more = true;
      } else {
        _loading = true;
      }
    });
    try {
      final page = await _fetch(
        ref.read(apiClientProvider),
        widget.shopId,
        before: next ? _cursor : null,
      );
      if (!mounted) return;
      setState(() {
        _first ??= page;
        _reviews.addAll(page.reviews);
        _cursor = page.nextCursor;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _more = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final first = _first;
    return Scaffold(
      backgroundColor: AppColors.homeBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: r.headerPadding(),
              child: Row(
                children: [
                  const AppBackButton(),
                  SizedBox(width: r.headerBackGap),
                  Expanded(
                    child: Text(
                      'Ratings & reviews',
                      style: GoogleFonts.figtree(
                        fontSize: r.sp(22),
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading && first == null
                  ? const Center(child: CircularProgressIndicator())
                  : _failed && first == null
                  ? Center(
                      child: TextButton(
                        onPressed: _load,
                        child: const Text('Could not load. Retry'),
                      ),
                    )
                  : ListView(
                      padding: r.screenPadding.copyWith(
                        top: r.rw(4),
                        bottom: MediaQuery.paddingOf(context).bottom + r.rw(24),
                      ),
                      children: [
                        if (first != null) _Summary(page: first),
                        VGapPx(16),
                        if (_reviews.isEmpty)
                          Padding(
                            padding: EdgeInsets.all(r.rw(24)),
                            child: Text(
                              'No written reviews yet.',
                              textAlign: TextAlign.center,
                              style: AppText.body(
                                context,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        for (final review in _reviews) ...[
                          ReviewCard(review: review),
                          VGapPx(10),
                        ],
                        if (_cursor != null)
                          Center(
                            child: _more
                                ? const Padding(
                                    padding: EdgeInsets.all(12),
                                    child: CircularProgressIndicator(),
                                  )
                                : TextButton(
                                    onPressed: () => _load(next: true),
                                    child: Text(
                                      _failed
                                          ? 'Could not load. Retry'
                                          : 'Show more',
                                    ),
                                  ),
                          ),
                        VGapPx(8),
                        Text(
                          'Only customers with a completed order can rate.',
                          textAlign: TextAlign.center,
                          style: AppText.caption(context),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.page});

  final ShopReviewsPage page;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final total = page.count == 0 ? 1 : page.count;
    return Container(
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.navySoft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                page.count == 0 ? '—' : page.average.toStringAsFixed(1),
                style: GoogleFonts.figtree(
                  fontSize: r.sp(38),
                  fontWeight: FontWeight.w800,
                  color: AppColors.navy,
                  height: 1,
                ),
              ),
              VGapPx(6),
              StarRow(rating: page.average.round(), size: r.sp(16)),
              VGapPx(4),
              Text(
                '${page.count} rating${page.count == 1 ? '' : 's'}',
                style: AppText.caption(context),
              ),
            ],
          ),
          HGapPx(20),
          Expanded(
            child: Column(
              children: [
                for (var star = 5; star >= 1; star--)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: r.rw(2.5)),
                    child: Row(
                      children: [
                        Text('$star', style: AppText.caption(context)),
                        HGapPx(6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (page.breakdown[star] ?? 0) / total,
                              minHeight: 6,
                              backgroundColor: AppColors.surface,
                              color: const Color(0xFFFBBF24),
                            ),
                          ),
                        ),
                      ],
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

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, required this.size});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: const Color(0xFFFBBF24),
        ),
    ],
  );
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});

  final ShopReview review;

  static String _when(DateTime? date) {
    if (date == null) return '';
    final days = DateTime.now().difference(date).inDays;
    if (days < 1) return 'Today';
    if (days < 7) return '$days day${days == 1 ? '' : 's'} ago';
    if (days < 30) return '${days ~/ 7} week${days ~/ 7 == 1 ? '' : 's'} ago';
    return '${days ~/ 30} month${days ~/ 30 == 1 ? '' : 's'} ago';
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final comment = review.comment;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                LucideIcons.circleUser,
                size: r.rw(18),
                color: AppColors.navy,
              ),
              HGapPx(8),
              Expanded(
                child: Text(
                  review.reviewerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title(context),
                ),
              ),
              Text(_when(review.createdAt), style: AppText.caption(context)),
            ],
          ),
          VGapPx(6),
          StarRow(rating: review.rating, size: r.sp(15)),
          if (comment != null && comment.isNotEmpty) ...[
            VGapPx(8),
            Text(comment, style: AppText.body(context)),
          ],
        ],
      ),
    );
  }
}
