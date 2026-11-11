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
  final detailsController = TextEditingController();
  CustomerReportReasonApi? selectedReason;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (sheetContext) {
      return StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                r.rw(20),
                r.rh(16),
                r.rw(20),
                r.rh(20) + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Report $customerName',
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
                        selected: selectedReason == option.$1,
                        onTap: () {
                          setSheetState(() => selectedReason = option.$1);
                        },
                      ),
                    VGapPx(8),
                    TextField(
                      controller: detailsController,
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
                        onPressed: selectedReason == null
                            ? null
                            : () => _submit(
                                context: context,
                                sheetContext: sheetContext,
                                ref: ref,
                                reason: selectedReason!,
                                reportedUserId: reportedUserId,
                                orderId: orderId,
                                details: detailsController.text,
                              ),
                        child: const Text('Submit'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  ).whenComplete(detailsController.dispose);
}

Future<void> _submit({
  required BuildContext context,
  required BuildContext sheetContext,
  required WidgetRef ref,
  required CustomerReportReasonApi reason,
  String? reportedUserId,
  String? orderId,
  String? details,
}) async {
  Navigator.pop(sheetContext);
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
      const SnackBar(
        content: Text('Report submitted. Our team will review it.'),
      ),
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
