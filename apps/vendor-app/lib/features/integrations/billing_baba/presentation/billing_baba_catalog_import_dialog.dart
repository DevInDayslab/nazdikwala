import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/api_client.dart';
import '../data/billing_baba_integration_repository.dart';

class BillingBabaCatalogImportCandidate {
  BillingBabaCatalogImportCandidate({
    required this.billingBabaItemId,
    required this.name,
    required this.suggestedPriceMinor,
    required this.suggestedMrpMinor,
  });

  final String billingBabaItemId;
  final String name;
  int suggestedPriceMinor;
  int suggestedMrpMinor;

  static String _idFromJson(dynamic raw) {
    if (raw == null) return '';
    return raw.toString().trim();
  }

  factory BillingBabaCatalogImportCandidate.fromJson(Map<String, dynamic> json) {
    return BillingBabaCatalogImportCandidate(
      billingBabaItemId: _idFromJson(json['billing_baba_item_id']),
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'Item',
      suggestedPriceMinor:
          (json['suggested_price_minor'] as num?)?.toInt() ?? 0,
      suggestedMrpMinor: (json['suggested_mrp_minor'] as num?)?.toInt() ?? 0,
    );
  }
}

Future<void> showBillingBabaCatalogImportFlow(
  BuildContext context,
  BillingBabaIntegrationRepository repository,
) async {
  Map<String, dynamic> payload;
  try {
    payload = await repository.listCatalogImportCandidates(limit: 100);
  } on ApiException catch (e) {
    if (!context.mounted) return;
    final code = e.code;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          code != null && code.isNotEmpty
              ? '${e.message} ($code)'
              : e.message,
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

  final unmapped = (payload['unmapped_count'] as num?)?.toInt() ?? 0;
  final raw = payload['data'];
  final candidates = <BillingBabaCatalogImportCandidate>[];
  if (raw is List) {
    for (final row in raw) {
      if (row is! Map) continue;
      try {
        final parsed = BillingBabaCatalogImportCandidate.fromJson(
          Map<String, dynamic>.from(row),
        );
        if (parsed.billingBabaItemId.isEmpty) continue;
        candidates.add(parsed);
      } on Object {
        continue;
      }
    }
  }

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

  await showDialog<void>(
    context: context,
    builder: (ctx) => _BillingBabaCatalogImportDialog(
      candidates: candidates,
      repository: repository,
    ),
  );
}

class _BillingBabaCatalogImportDialog extends StatefulWidget {
  const _BillingBabaCatalogImportDialog({
    required this.candidates,
    required this.repository,
  });

  final List<BillingBabaCatalogImportCandidate> candidates;
  final BillingBabaIntegrationRepository repository;

  @override
  State<_BillingBabaCatalogImportDialog> createState() =>
      _BillingBabaCatalogImportDialogState();
}

class _BillingBabaCatalogImportDialogState
    extends State<_BillingBabaCatalogImportDialog> {
  final _selected = <String>{};
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _selected.addAll(widget.candidates.map((row) => row.billingBabaItemId));
  }

  String _formatMinor(int minor) =>
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0)
          .format(minor / 100);

  Future<void> _import() async {
    if (_selected.isEmpty) return;
    setState(() => _busy = true);
    try {
      final items = widget.candidates
          .where((row) => _selected.contains(row.billingBabaItemId))
          .map(
            (row) => {
              'billing_baba_item_id': row.billingBabaItemId,
              'price_minor': row.suggestedPriceMinor,
              'mrp_minor': row.suggestedMrpMinor,
              'is_available': true,
            },
          )
          .toList();
      final result = await widget.repository.importCatalogProducts(items: items);
      if (!mounted) return;
      final count = (result['imported_count'] as num?)?.toInt() ?? items.length;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Imported $count item(s).')),
      );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Import failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSelected = _selected.length == widget.candidates.length;
    return AlertDialog(
      title: const Text('Select items to import'),
      content: SizedBox(
        width: double.maxFinite,
        height: 380,
        child: Column(
          children: [
            CheckboxListTile(
              value: allSelected,
              tristate: _selected.isNotEmpty && !allSelected,
              onChanged: _busy
                  ? null
                  : (value) {
                      setState(() {
                        if (value == true) {
                          _selected
                            ..clear()
                            ..addAll(
                              widget.candidates
                                  .map((c) => c.billingBabaItemId),
                            );
                        } else {
                          _selected.clear();
                        }
                      });
                    },
              title: const Text('Select all'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.candidates.length,
                itemBuilder: (context, index) {
                  final row = widget.candidates[index];
                  final checked = _selected.contains(row.billingBabaItemId);
                  return CheckboxListTile(
                    value: checked,
                    onChanged: _busy
                        ? null
                        : (value) {
                            setState(() {
                              if (value == true) {
                                _selected.add(row.billingBabaItemId);
                              } else {
                                _selected.remove(row.billingBabaItemId);
                              }
                            });
                          },
                    title: Text(row.name),
                    subtitle: Text(
                      'Price ${_formatMinor(row.suggestedPriceMinor)} · MRP ${_formatMinor(row.suggestedMrpMinor)}',
                    ),
                    secondary: checked
                        ? SizedBox(
                            width: 88,
                            child: TextFormField(
                              enabled: !_busy,
                              initialValue:
                                  (row.suggestedPriceMinor / 100).toStringAsFixed(0),
                              decoration: const InputDecoration(
                                labelText: '₹',
                                isDense: true,
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (value) {
                                final parsed = double.tryParse(value);
                                if (parsed != null) {
                                  row.suggestedPriceMinor =
                                      (parsed * 100).round();
                                }
                              },
                            ),
                          )
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy || _selected.isEmpty ? null : _import,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text('Import ${_selected.length}'),
        ),
      ],
    );
  }
}