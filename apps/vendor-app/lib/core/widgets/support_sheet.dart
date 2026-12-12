import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../legal/legal_content.dart';
import '../theme/app_colors.dart';

/// How a vendor reaches Gloxal support; works before and after approval.
Future<void> showSupportSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (_) => const _SupportSheet(),
  );
}

class _SupportSheet extends StatelessWidget {
  const _SupportSheet();

  Future<void> _email(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: LegalContent.supportEmail,
      query: 'subject=${Uri.encodeComponent('Gloxal vendor support')}',
    );
    var opened = false;
    try {
      opened = await launchUrl(uri);
    } on PlatformException {
      opened = false;
    }
    if (!opened && context.mounted) await _copy(context);
  }

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await Clipboard.setData(
      const ClipboardData(text: LegalContent.supportEmail),
    );
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('Support email copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Need help?',
              style: GoogleFonts.inter(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: AppColors.vendorDark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Write to us with your shop name and registered mobile number.',
              style: GoogleFonts.inter(
                fontSize: 13.5,
                height: 1.45,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(
                backgroundColor: AppColors.pendingBg,
                child: Icon(
                  Icons.mail_outline_rounded,
                  color: AppColors.brandOrange,
                ),
              ),
              title: Text(
                'Email support',
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.vendorDark,
                ),
              ),
              subtitle: const Text(LegalContent.supportEmail),
              trailing: IconButton(
                tooltip: 'Copy email address',
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () => _copy(context),
              ),
              onTap: () => _email(context),
            ),
          ],
        ),
      ),
    );
  }
}
