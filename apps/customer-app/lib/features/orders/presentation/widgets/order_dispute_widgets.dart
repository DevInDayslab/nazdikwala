import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../../core/theme/app_text.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../data/orders_models.dart';

const _reasons = [
  'I paid but it is not confirmed',
  'Amount charged is wrong',
  'Items missing or wrong',
  'Order not delivered',
  'Something else',
];

/// Asks what went wrong. Returns the reason to send, or null if dismissed.
Future<String?> showOpenDisputeSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _OpenDisputeSheet(),
  );
}

class _OpenDisputeSheet extends StatefulWidget {
  const _OpenDisputeSheet();

  @override
  State<_OpenDisputeSheet> createState() => _OpenDisputeSheetState();
}

class _OpenDisputeSheetState extends State<_OpenDisputeSheet> {
  final _details = TextEditingController();
  String? _reason;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  bool get _ready =>
      _reason != null &&
      (_reason != _reasons.last || _details.text.trim().length >= 3);

  void _submit() {
    final details = _details.text.trim();
    Navigator.of(
      context,
    ).pop(details.isEmpty ? _reason! : '$_reason: $details');
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        r.rw(20),
        0,
        r.rw(20),
        r.rw(16) + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('What went wrong?', style: AppText.headline(context)),
          VGapPx(4),
          Text(
            'Gloxal will review this with the shop.',
            style: AppText.body(context, color: AppColors.textSecondary),
          ),
          VGapPx(8),
          RadioGroup<String>(
            groupValue: _reason,
            onChanged: (value) => setState(() => _reason = value),
            child: Column(
              children: [
                for (final reason in _reasons)
                  RadioListTile<String>(
                    value: reason,
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    activeColor: AppColors.navy,
                    title: Text(reason, style: AppText.body(context)),
                  ),
              ],
            ),
          ),
          VGapPx(8),
          TextField(
            controller: _details,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              hintText: 'Add details, e.g. UPI reference number',
            ),
          ),
          VGapPx(8),
          PrimaryButton(
            label: 'Submit dispute',
            pill: true,
            onPressed: _ready ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Where a dispute stands and what happens next.
class OrderDisputeCard extends StatelessWidget {
  const OrderDisputeCard({super.key, required this.dispute});

  final OrderDispute dispute;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final open = dispute.status == 'OPEN';
    final raised = dispute.createdAt;

    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: open ? AppColors.warningBg : AppColors.successBg,
        borderRadius: BorderRadius.circular(r.radiusLg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            open ? LucideIcons.clock : LucideIcons.circleCheck,
            size: r.sp(20),
            color: open ? AppColors.warning : AppColors.success,
          ),
          HGapPx(10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  open ? 'Dispute under review' : 'Dispute closed',
                  style: AppText.title(context),
                ),
                VGapPx(4),
                Text(dispute.reason, style: AppText.body(context)),
                VGapPx(6),
                Text(
                  [
                    if (raised != null)
                      'Raised ${MaterialLocalizations.of(context).formatMediumDate(raised.toLocal())}',
                    open
                        ? "We'll notify you once it is reviewed."
                        : (dispute.resolutionNotes ?? 'Reviewed by Gloxal.'),
                  ].join(' · '),
                  style: AppText.caption(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
