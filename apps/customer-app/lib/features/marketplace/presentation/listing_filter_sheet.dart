import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/primary_button.dart';
import '../data/listing_models.dart';

/// Returns the new filter, or null when the sheet is dismissed.
Future<ListingFilter?> showListingFilterSheet(
  BuildContext context,
  ListingFilter filter,
) => showModalBottomSheet<ListingFilter>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  builder: (context) => _FilterSheet(filter),
);

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.filter);

  final ListingFilter filter;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late var _sort = widget.filter.sort;
  late var _radius = widget.filter.radiusKm;
  late var _free = widget.filter.freeOnly;
  late final _conditions = {...widget.filter.conditions};
  late final _min = TextEditingController(
    text: widget.filter.minPrice?.toString() ?? '',
  );
  late final _max = TextEditingController(
    text: widget.filter.maxPrice?.toString() ?? '',
  );

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _reset() => setState(() {
    _sort = ListingSort.nearby;
    _radius = null;
    _free = false;
    _conditions.clear();
    _min.clear();
    _max.clear();
  });

  void _apply() {
    var min = _free ? null : int.tryParse(_min.text);
    var max = _free ? null : int.tryParse(_max.text);
    if (min != null && max != null && min > max) (min, max) = (max, min);
    Navigator.of(context).pop(
      ListingFilter(
        category: widget.filter.category,
        query: widget.filter.query,
        conditions: _conditions,
        freeOnly: _free,
        minPrice: min,
        maxPrice: max,
        radiusKm: _radius,
        sort: _sort,
      ),
    );
  }

  Widget _chips<T>(
    List<(T, String)> items, {
    required bool Function(T) selected,
    required ValueChanged<T> onTap,
  }) => Wrap(
    spacing: context.r.rw(8),
    runSpacing: context.r.rw(8),
    children: [
      for (final (value, label) in items)
        ChoiceChip(
          label: Text(label),
          selected: selected(value),
          onSelected: (_) => setState(() => onTap(value)),
          showCheckmark: false,
          selectedColor: AppColors.navy,
          backgroundColor: AppColors.tile,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          labelStyle: AppText.label(
            context,
            color: selected(value) ? Colors.white : AppColors.textSecondary,
          ),
        ),
    ],
  );

  Widget _title(String text) => Padding(
    padding: EdgeInsets.only(top: context.r.rw(18), bottom: context.r.rw(8)),
    child: Text(text, style: AppText.title(context)),
  );

  Widget _priceField(TextEditingController controller, String hint) => Expanded(
    child: TextField(
      controller: controller,
      enabled: !_free,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(8),
      ],
      decoration: InputDecoration(hintText: hint, prefixText: '₹ '),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: r.rw(20)),
            child: Row(
              children: [
                Expanded(
                  child: Text('Filters', style: AppText.headline(context)),
                ),
                TextButton(onPressed: _reset, child: const Text('Reset')),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: r.rw(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _title('Sort by'),
                  _chips<ListingSort>(
                    [for (final sort in ListingSort.values) (sort, sort.label)],
                    selected: (value) => value == _sort,
                    onTap: (value) => _sort = value,
                  ),
                  _title('Distance'),
                  _chips<int?>(
                    const [
                      (null, 'Any'),
                      (2, '2 km'),
                      (5, '5 km'),
                      (10, '10 km'),
                      (25, '25 km'),
                    ],
                    selected: (value) => value == _radius,
                    onTap: (value) => _radius = value,
                  ),
                  _title('Condition'),
                  _chips<String>(
                    [for (final c in listingConditions) (c, c)],
                    selected: _conditions.contains,
                    onTap: (value) => _conditions.contains(value)
                        ? _conditions.remove(value)
                        : _conditions.add(value),
                  ),
                  _title('Price'),
                  Row(
                    children: [
                      _priceField(_min, 'Min'),
                      HGapPx(12),
                      _priceField(_max, 'Max'),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Free items only',
                      style: AppText.body(context),
                    ),
                    value: _free,
                    onChanged: (value) => setState(() => _free = value),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(20),
                r.rw(8),
                r.rw(20),
                r.rw(12),
              ),
              child: PrimaryButton(label: 'Show results', onPressed: _apply),
            ),
          ),
        ],
      ),
    );
  }
}
