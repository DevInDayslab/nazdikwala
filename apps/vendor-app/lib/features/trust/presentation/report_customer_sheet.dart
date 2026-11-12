import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../data/report_repository.dart';

typedef _ReasonOption = (CustomerReportReasonApi, String);

const _vendorReportReasonOptions = <_ReasonOption>[
  (CustomerReportReasonApi.fraud, 'Fraud'),
  (CustomerReportReasonApi.harassment, 'Harassment'),
  (CustomerReportReasonApi.other, 'Other'),
];

/// Opens a bottom sheet for the vendor to report a customer (chat, inbox, or order).
Future<void> showReportCustomerSheet({
  required BuildContext context,
  required WidgetRef ref,
  required String customerName,
  String? reportedUserId,
  String? orderId,
}) async {
  if (reportedUserId == null && orderId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cannot report this customer right now')),
    );
    return;
  }

  final r = context.r;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (sheetContext) {
      return _ReportCustomerSheet(
        customerName: customerName,
        onSubmit: (reason, details) {
          Navigator.pop(sheetContext);
          _submit(
            context: context,
            ref: ref,
            reason: reason,
            reportedUserId: reportedUserId,
            orderId: orderId,
            details: details,
          );
        },
      );
    },
  );
}

class _ReportCustomerSheet extends StatefulWidget {
  const _ReportCustomerSheet({
    required this.customerName,
    required this.onSubmit,
  });

  final String customerName;
  final void Function(CustomerReportReasonApi reason, String? details) onSubmit;

  @override
  State<_ReportCustomerSheet> createState() => _ReportCustomerSheetState();
}

class _ReportCustomerSheetState extends State<_ReportCustomerSheet> {
  final _detailsController = TextEditingController();
  CustomerReportReasonApi? _selectedReason;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        r.rw(20),
        r.rh(16),
        r.rw(20),
        r.rh(20) + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report ${widget.customerName}',
              style: GoogleFonts.inter(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            VGapPx(6),
            Text(
              'Describe the issue. Reports are reviewed by the Nazdikwala team.',
              style: GoogleFonts.inter(
                fontSize: r.sp(13),
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            VGapPx(12),
            for (final option in _vendorReportReasonOptions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(option.$2),
                selected: _selectedReason == option.$1,
                onTap: () => setState(() => _selectedReason = option.$1),
              ),
            VGapPx(8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Additional details',
                hintText: 'Optional',
              ),
            ),
            VGapPx(12),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _selectedReason == null
                    ? null
                    : () => widget.onSubmit(
                          _selectedReason!,
                          _detailsController.text,
                        ),
                child: const Text('Submit'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _submit({
  required BuildContext context,
  required WidgetRef ref,
  required CustomerReportReasonApi reason,
  String? reportedUserId,
  String? orderId,
  String? details,
}) async {
  final trimmed = details?.trim();

  if (!AppConfig.useApi) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report submitted')),
    );
    return;
  }

  try {
    await ref.read(reportRepositoryProvider).createCustomerReport(
          reason: reason,
          reportedUserId: reportedUserId,
          orderId: orderId,
          details: trimmed,
        );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report submitted. Our team will review it.')),
    );
  } on ApiException catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.message)),
    );
  } on Object catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }
}
