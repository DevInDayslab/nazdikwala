import 'package:flutter/material.dart';

import '../../../core/theme/app_responsive.dart';
import '../../messages/presentation/messages_navigation.dart';
import '../data/search_mock_data.dart';
import '../data/search_models.dart';
import 'widgets/search_filter_chips.dart';
import 'widgets/search_locked_section.dart';
import 'widgets/search_premium_card.dart';
import 'widgets/search_result_card.dart';
import 'widgets/search_top_bar.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialQuery = SearchMockData.query,
    this.initialFilters = SearchMockData.filters,
    this.results = SearchMockData.results,
    this.lockedRegion = SearchMockData.lockedRegion,
  });

  final String initialQuery;
  final List<SearchFilterChipData> initialFilters;
  final List<SearchResultItem> results;
  final SearchLockedRegionData lockedRegion;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late List<SearchFilterChipData> _filters;

  @override
  void initState() {
    super.initState();
    _filters = List.of(widget.initialFilters);
  }

  void _removeFilter(String id) {
    setState(() {
      _filters.removeWhere((filter) => filter.id == id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SearchTopBar(
              query: widget.initialQuery,
              onChatTap: () => openMessages(context),
            ),
            VGapPx(12),
            SearchFilterChips(
              filters: _filters,
              onRemove: _removeFilter,
            ),
            VGapPx(16),
            ...widget.results.map(
              (result) => Padding(
                padding: EdgeInsets.only(bottom: r.rh(12)),
                child: SearchResultCard(
                  item: result,
                  onChatSeller: () =>
                      openSellerChat(context, result.sellerName),
                ),
              ),
            ),
            const SearchPremiumCard(),
            VGapPx(16),
            SearchLockedSection(data: widget.lockedRegion),
            VGapPx(16),
          ],
        ),
      ),
    );
  }
}
