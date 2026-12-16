import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';

const _star = Color(0xFFFBBF24);

class _Review {
  _Review(Map<String, dynamic> json)
    : rating = (json['rating'] as num?)?.toInt() ?? 0,
      name = json['reviewerName'] as String? ?? 'Customer',
      comment = (json['comment'] as String?)?.trim(),
      date = DateTime.tryParse(json['createdAt'] as String? ?? '');

  final int rating;
  final String name;
  final String? comment;
  final DateTime? date;
}

/// What customers rated the shop. Only people with a completed order can.
class VendorReviewsScreen extends ConsumerStatefulWidget {
  const VendorReviewsScreen({super.key});

  @override
  ConsumerState<VendorReviewsScreen> createState() => _State();
}

class _State extends ConsumerState<VendorReviewsScreen> {
  final _reviews = <_Review>[];
  Map<int, int> _breakdown = {};
  double _average = 0;
  int _count = 0;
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
      // A refresh keeps the list on screen; the pull indicator shows progress.
      next ? _more = true : _loading = _count == 0;
    });
    try {
      final body = await ref
          .read(apiClientProvider)
          .getJson(
            '/v1/vendors/me/reviews',
            queryParameters: {
              'limit': 20,
              if (next && _cursor != null) 'before': _cursor,
            },
          );
      if (!mounted) return;
      final summary = body['summary'] as Map<String, dynamic>? ?? const {};
      final breakdown =
          summary['breakdown'] as Map<String, dynamic>? ?? const {};
      setState(() {
        _average = (summary['average'] as num?)?.toDouble() ?? 0;
        _count = (summary['count'] as num?)?.toInt() ?? 0;
        _breakdown = {
          for (var s = 1; s <= 5; s++)
            s: (breakdown['$s'] as num?)?.toInt() ?? 0,
        };
        if (!next) _reviews.clear();
        _reviews.addAll([
          for (final item in body['data'] as List<dynamic>? ?? const [])
            _Review(item as Map<String, dynamic>),
        ]);
        _cursor = body['nextCursor'] as String?;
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

  static String _when(DateTime? d) {
    if (d == null) return '';
    final days = DateTime.now().difference(d).inDays;
    if (days < 1) return 'Today';
    if (days < 7) return '$days day${days == 1 ? '' : 's'} ago';
    if (days < 30) return '${days ~/ 7} week${days ~/ 7 == 1 ? '' : 's'} ago';
    return '${days ~/ 30} month${days ~/ 30 == 1 ? '' : 's'} ago';
  }

  Widget _stars(int rating, double size) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: _star,
        ),
    ],
  );

  Widget _summary() {
    final total = _count == 0 ? 1 : _count;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _count == 0 ? '—' : _average.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(height: 6),
              _stars(_average.round(), 16),
              const SizedBox(height: 4),
              Text(
                '$_count rating${_count == 1 ? '' : 's'}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              children: [
                for (var s = 5; s >= 1; s--)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2.5),
                    child: Row(
                      children: [
                        Text(
                          '$s',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: (_breakdown[s] ?? 0) / total,
                              minHeight: 6,
                              backgroundColor: AppColors.background,
                              color: _star,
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

  Widget _card(_Review review) {
    final comment = review.comment;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                LucideIcons.circleUser,
                size: 18,
                color: AppColors.vendorDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  review.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                _when(review.date),
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _stars(review.rating, 15),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(comment, style: const TextStyle(height: 1.4)),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Ratings & reviews'),
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _failed && _reviews.isEmpty && _count == 0
          ? Center(
              child: TextButton(
                onPressed: _load,
                child: const Text('Could not load. Retry'),
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  MediaQuery.paddingOf(context).bottom + 24,
                ),
                children: [
                  _summary(),
                  const SizedBox(height: 16),
                  if (_reviews.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'No reviews yet. After an order is completed, the '
                        'customer is asked to rate your shop.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  for (final review in _reviews) ...[
                    _card(review),
                    const SizedBox(height: 10),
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
                              child: const Text('Show more'),
                            ),
                    ),
                ],
              ),
            ),
    );
  }
}
