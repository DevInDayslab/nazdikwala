import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_url_resolver.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../catalog/presentation/catalog_product_image.dart';
import '../data/billing_baba_integration_repository.dart';

class BillingBabaCatalogImportCandidate {
  BillingBabaCatalogImportCandidate({
    required this.billingBabaItemId,
    required this.name,
    required this.suggestedPriceMinor,
    required this.suggestedMrpMinor,
    this.imageUrl,
  });

  final String billingBabaItemId;
  final String name;
  int suggestedPriceMinor;
  int suggestedMrpMinor;
  final String? imageUrl;

  static String _idFromJson(dynamic raw) {
    if (raw == null) return '';
    return raw.toString().trim();
  }

  factory BillingBabaCatalogImportCandidate.fromJson(
    Map<String, dynamic> json,
  ) {
    return BillingBabaCatalogImportCandidate(
      billingBabaItemId: _idFromJson(json['billing_baba_item_id']),
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Item',
      suggestedPriceMinor:
          (json['suggested_price_minor'] as num?)?.toInt() ?? 0,
      suggestedMrpMinor: (json['suggested_mrp_minor'] as num?)?.toInt() ?? 0,
      imageUrl: ApiUrlResolver.resolve(json['image_url'] as String?),
    );
  }
}

List<BillingBabaCatalogImportCandidate> _parseCatalogImportCandidates(
  List<Map<String, dynamic>> rows,
) {
  final candidates = <BillingBabaCatalogImportCandidate>[];
  for (final row in rows) {
    try {
      final parsed = BillingBabaCatalogImportCandidate.fromJson(row);
      if (parsed.billingBabaItemId.isEmpty) continue;
      candidates.add(parsed);
    } on Object {
      continue;
    }
  }
  return candidates;
}

Future<int> _importCatalogCandidates(
  BillingBabaIntegrationRepository repository,
  List<BillingBabaCatalogImportCandidate> candidates,
) async {
  if (candidates.isEmpty) return 0;
  var imported = 0;
  for (var offset = 0; offset < candidates.length; offset += 100) {
    final end = (offset + 100).clamp(0, candidates.length);
    final chunk = candidates.sublist(offset, end);
    final items = chunk
        .map(
          (row) => {
            'billing_baba_item_id': row.billingBabaItemId,
            'price_minor': row.suggestedPriceMinor,
            'mrp_minor': row.suggestedMrpMinor,
            'is_available': true,
          },
        )
        .toList();
    final result = await repository.importCatalogProducts(items: items);
    imported += billingBabaCatalogImportCount(result, items.length);
  }
  return imported;
}

/// Authoritative count for catalog import success messaging (`created` wins over
/// `imported_count`, which can be wrong when a `data` wrapper is partially peeled).
int billingBabaCatalogImportCount(
  Map<String, dynamic> result,
  int requestedItemCount,
) {
  final created = result['created'];
  if (created is List) return created.length;
  final imported = result['imported_count'];
  if (imported is num) return imported.toInt();
  if (imported is String) {
    return int.tryParse(imported) ?? requestedItemCount;
  }
  return requestedItemCount;
}

Future<void> showBillingBabaCatalogImportFlow(
  BuildContext context,
  BillingBabaIntegrationRepository repository, {
  bool autoImportAll = false,
}) async {
  Map<String, dynamic> payload;
  List<BillingBabaCatalogImportCandidate> candidates;
  try {
    final rows = await repository.fetchAllCatalogImportCandidateRows();
    candidates = _parseCatalogImportCandidates(rows);
    payload = {
      'unmapped_count': candidates.length,
      'data': rows,
    };
  } on ApiException catch (e) {
    if (!context.mounted) return;
    final code = e.code;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          code != null && code.isNotEmpty ? '${e.message} ($code)' : e.message,
        ),
      ),
    );
    return;
  } on Object catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not load Billing Baba items: $e')),
    );
    return;
  }

  final unmapped =
      (payload['unmapped_count'] as num?)?.toInt() ?? candidates.length;

  if (candidates.isEmpty) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          unmapped > 0
              ? 'Found $unmapped Billing Baba item(s) but could not load the list. '
                    'Try again in a moment or contact support.'
              : 'Catalog is up to date — no new Billing Baba items to import.',
        ),
      ),
    );
    return;
  }

  if (autoImportAll) {
    if (!context.mounted) return;
    try {
      final count = await _importCatalogCandidates(repository, candidates);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count > 0
                ? 'Imported $count item(s) from Billing Baba.'
                : 'Catalog is up to date — no new Billing Baba items to import.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } on Object catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Catalog import failed: $e')),
      );
    }
    return;
  }

  final allowed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Import items from Billing Baba?'),
      content: Text(
        'Billing Baba has $unmapped item(s) not on your Nazdikwala catalog yet. '
        'Choose what to list and set marketplace prices.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  if (allowed != true || !context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _BillingBabaCatalogImportSheet(
      candidates: candidates,
      repository: repository,
    ),
  );
}

enum _ImportListFilter { all, selectedOnly, unselectedOnly }

class _BillingBabaCatalogImportSheet extends StatefulWidget {
  const _BillingBabaCatalogImportSheet({
    required this.candidates,
    required this.repository,
  });

  final List<BillingBabaCatalogImportCandidate> candidates;
  final BillingBabaIntegrationRepository repository;

  @override
  State<_BillingBabaCatalogImportSheet> createState() =>
      _BillingBabaCatalogImportSheetState();
}

class _BillingBabaCatalogImportSheetState
    extends State<_BillingBabaCatalogImportSheet> {
  final _selected = <String>{};
  final _searchController = TextEditingController();
  var _busy = false;
  var _filter = _ImportListFilter.all;
  String _searchQuery = '';

  static final _moneyFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.candidates.map((row) => row.billingBabaItemId));
    _searchController.addListener(() {
      setState(
        () => _searchQuery = _searchController.text.trim().toLowerCase(),
      );
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatMinor(int minor) => _moneyFormat.format(minor / 100);

  List<BillingBabaCatalogImportCandidate> get _visibleCandidates {
    return widget.candidates.where((row) {
      if (_searchQuery.isNotEmpty &&
          !row.name.toLowerCase().contains(_searchQuery)) {
        return false;
      }
      final checked = _selected.contains(row.billingBabaItemId);
      switch (_filter) {
        case _ImportListFilter.all:
          return true;
        case _ImportListFilter.selectedOnly:
          return checked;
        case _ImportListFilter.unselectedOnly:
          return !checked;
      }
    }).toList();
  }

  bool? get _selectAllValue {
    if (_selected.isEmpty) return false;
    if (_selected.length == widget.candidates.length) return true;
    return null;
  }

  Future<void> _import() async {
    if (_selected.isEmpty) return;
    setState(() => _busy = true);
    try {
      final selected = widget.candidates
          .where((row) => _selected.contains(row.billingBabaItemId))
          .toList();
      final count = await _importCatalogCandidates(widget.repository, selected);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count item(s).')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  Future<void> _openFilterMenu() async {
    final r = context.r;
    final picked = await showModalBottomSheet<_ImportListFilter>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusLg)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: r.rh(8)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('All items'),
                  onTap: () => Navigator.pop(ctx, _ImportListFilter.all),
                ),
                ListTile(
                  title: const Text('Selected only'),
                  onTap: () =>
                      Navigator.pop(ctx, _ImportListFilter.selectedOnly),
                ),
                ListTile(
                  title: const Text('Not selected'),
                  onTap: () =>
                      Navigator.pop(ctx, _ImportListFilter.unselectedOnly),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) setState(() => _filter = picked);
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.92;
    final visible = _visibleCandidates;
    final allSelected = _selected.length == widget.candidates.length;

    return Padding(
      padding: EdgeInsets.only(top: r.rh(8)),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: sheetHeight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: r.rh(10)),
                Center(
                  child: Container(
                    width: r.rw(40),
                    height: r.rh(4),
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.screenGutter,
                    r.rh(16),
                    r.screenGutter,
                    0,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: r.rw(44),
                        height: r.rw(44),
                        decoration: BoxDecoration(
                          color: AppColors.pendingBg,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                        ),
                        child: Icon(
                          Icons.inventory_2_outlined,
                          color: AppColors.primary,
                          size: r.iconMd,
                        ),
                      ),
                      SizedBox(width: r.rw(12)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Select Items to Import',
                              style: TextStyle(
                                fontSize: r.sp(18),
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: r.rh(4)),
                            Text(
                              'Choose the items you want to import from Billing Baba.',
                              style: TextStyle(
                                fontSize: r.sp(13),
                                height: 1.35,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.screenGutter,
                    r.rh(14),
                    r.screenGutter,
                    0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          enabled: !_busy,
                          style: TextStyle(fontSize: r.sp(14)),
                          decoration: InputDecoration(
                            hintText: 'Search items...',
                            hintStyle: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: r.sp(14),
                            ),
                            prefixIcon: Icon(
                              Icons.search,
                              size: r.iconMd,
                              color: AppColors.textMuted,
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: r.rh(12),
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(r.radiusMd),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(r.radiusMd),
                              borderSide: const BorderSide(
                                color: AppColors.border,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: r.rw(10)),
                      Material(
                        color: AppColors.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(r.radiusMd),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: InkWell(
                          onTap: _busy ? null : _openFilterMenu,
                          borderRadius: BorderRadius.circular(r.radiusMd),
                          child: SizedBox(
                            width: r.rw(48),
                            height: r.rw(48),
                            child: Icon(
                              Icons.tune_rounded,
                              color: AppColors.textSecondary,
                              size: r.iconMd,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    r.screenGutter,
                    r.rh(14),
                    r.screenGutter,
                    r.rh(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_selected.length} of ${widget.candidates.length} items selected',
                          style: TextStyle(
                            fontSize: r.sp(13),
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _busy
                            ? null
                            : () {
                                setState(() {
                                  if (allSelected) {
                                    _selected.clear();
                                  } else {
                                    _selected
                                      ..clear()
                                      ..addAll(
                                        widget.candidates.map(
                                          (c) => c.billingBabaItemId,
                                        ),
                                      );
                                  }
                                });
                              },
                        borderRadius: BorderRadius.circular(r.radiusSm),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: r.rw(4),
                            vertical: r.rh(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _ImportCheckbox(
                                value: _selectAllValue,
                                onChanged: _busy
                                    ? null
                                    : (value) {
                                        setState(() {
                                          if (value == true) {
                                            _selected
                                              ..clear()
                                              ..addAll(
                                                widget.candidates.map(
                                                  (c) => c.billingBabaItemId,
                                                ),
                                              );
                                          } else {
                                            _selected.clear();
                                          }
                                        });
                                      },
                              ),
                              SizedBox(width: r.rw(6)),
                              Text(
                                'Select all',
                                style: TextStyle(
                                  fontSize: r.sp(13),
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: r.screenGutter),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: r.rw(10),
                      vertical: r.rh(10),
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(r.radiusMd),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: r.rw(76)),
                        Expanded(
                          child: Text(
                            'Item',
                            style: TextStyle(
                              fontSize: r.sp(12),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: r.rw(68),
                          child: Text(
                            'Price (₹)',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(width: r.rw(6)),
                        SizedBox(
                          width: r.rw(78),
                          child: Text(
                            'Selling Price (₹)',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: r.sp(11),
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      r.screenGutter,
                      0,
                      r.screenGutter,
                      r.rh(8),
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (context, index) {
                      final row = visible[index];
                      final checked = _selected.contains(row.billingBabaItemId);
                      return _ImportItemRow(
                        row: row,
                        checked: checked,
                        busy: _busy,
                        formatMinor: _formatMinor,
                        onToggle: (value) {
                          setState(() {
                            if (value) {
                              _selected.add(row.billingBabaItemId);
                            } else {
                              _selected.remove(row.billingBabaItemId);
                            }
                          });
                        },
                        onSellingPriceChanged: (minor) {
                          row.suggestedPriceMinor = minor;
                        },
                      );
                    },
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    r.screenGutter,
                    r.rh(12),
                    r.screenGutter,
                    r.rh(12) + MediaQuery.paddingOf(context).bottom,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${_selected.length} items selected',
                        style: TextStyle(
                          fontSize: r.sp(12),
                          color: AppColors.textMuted,
                        ),
                      ),
                      SizedBox(height: r.rh(10)),
                      Row(
                        children: [
                          Expanded(
                            child: SizedBox(
                              height: r.rh(48),
                              child: OutlinedButton(
                                onPressed: _busy
                                    ? null
                                    : () => Navigator.pop(context),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      r.radiusMd,
                                    ),
                                  ),
                                ),
                                child: const Text('Cancel'),
                              ),
                            ),
                          ),
                          SizedBox(width: r.rw(12)),
                          Expanded(
                            flex: 2,
                            child: SizedBox(
                              height: r.rh(48),
                              child: FilledButton.icon(
                                onPressed: _busy || _selected.isEmpty
                                    ? null
                                    : _import,
                                icon: _busy
                                    ? null
                                    : Icon(
                                        Icons.download_rounded,
                                        size: r.iconSm,
                                      ),
                                label: _busy
                                    ? SizedBox(
                                        width: r.rw(22),
                                        height: r.rw(22),
                                        child: const CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        'Import ${_selected.length} Items',
                                        style: TextStyle(fontSize: r.sp(14)),
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _ImportCheckbox extends StatelessWidget {
  const _ImportCheckbox({required this.value, required this.onChanged});

  final bool? value;
  final ValueChanged<bool?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final checked = value == true;
    final indeterminate = value == null;

    return SizedBox(
      width: r.rw(22),
      height: r.rw(22),
      child: Material(
        color: checked || indeterminate ? AppColors.primary : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r.rw(6)),
          side: BorderSide(
            color: checked || indeterminate
                ? AppColors.primary
                : AppColors.border,
            width: 1.5,
          ),
        ),
        child: InkWell(
          onTap: onChanged == null
              ? null
              : () {
                  if (indeterminate) {
                    onChanged!(true);
                  } else {
                    onChanged!(!checked);
                  }
                },
          borderRadius: BorderRadius.circular(r.rw(6)),
          child: checked || indeterminate
              ? Icon(
                  indeterminate ? Icons.remove : Icons.check,
                  size: r.sp(16),
                  color: Colors.white,
                )
              : null,
        ),
      ),
    );
  }
}

class _ImportItemRow extends StatelessWidget {
  const _ImportItemRow({
    required this.row,
    required this.checked,
    required this.busy,
    required this.formatMinor,
    required this.onToggle,
    required this.onSellingPriceChanged,
  });

  final BillingBabaCatalogImportCandidate row;
  final bool checked;
  final bool busy;
  final String Function(int minor) formatMinor;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onSellingPriceChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: r.rh(10)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _ImportCheckbox(
            value: checked,
            onChanged: busy ? null : (value) => onToggle(value == true),
          ),
          SizedBox(width: r.rw(8)),
          CatalogProductImage(
            name: row.name,
            size: r.rw(36),
            radius: r.radiusSm,
            imageUrl: row.imageUrl,
          ),
          SizedBox(width: r.rw(8)),
          Expanded(
            child: Text(
              row.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SizedBox(
            width: r.rw(68),
            child: Text(
              formatMinor(row.suggestedMrpMinor),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: r.sp(12),
                color: AppColors.textSecondary,
              ),
            ),
          ),
          SizedBox(width: r.rw(6)),
          SizedBox(
            width: r.rw(78),
            child: checked
                ? TextFormField(
                    enabled: !busy,
                    initialValue: (row.suggestedPriceMinor / 100)
                        .toStringAsFixed(2),
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: r.sp(12)),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}'),
                      ),
                    ],
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: r.rw(6),
                        vertical: r.rh(8),
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(r.rw(8)),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                    ),
                    onChanged: (value) {
                      final parsed = double.tryParse(value);
                      if (parsed != null) {
                        onSellingPriceChanged((parsed * 100).round());
                      }
                    },
                  )
                : Text(
                    formatMinor(row.suggestedPriceMinor),
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: r.sp(12),
                      color: AppColors.textSecondary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
