import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_responsive.dart';
import '../../../catalog/application/catalog_provider.dart';
import '../../../vendor/application/vendor_profile_provider.dart';
import '../application/billing_baba_integration_provider.dart';
import '../data/billing_baba_integration_repository.dart';
import '../domain/billing_baba_pairing_parser.dart';
import 'billing_baba_catalog_import_dialog.dart';
import 'billing_baba_qr_scanner_screen.dart';

Future<void> _afterBillingBabaCatalogSync(
  BuildContext context,
  WidgetRef ref, {
  bool autoImportAll = false,
}) async {
  final repo = ref.read(billingBabaIntegrationRepositoryProvider);
  await showBillingBabaCatalogImportFlow(
    context,
    repo,
    autoImportAll: autoImportAll,
  );
  if (!context.mounted) return;
  ref.invalidate(catalogProvider);
}

Future<void> _resyncWithCatalogImport(
  BuildContext context,
  WidgetRef ref,
  BillingBabaIntegrationNotifier notifier,
) async {
  try {
    await notifier.resync();
    if (!context.mounted) return;
    final err = ref.read(billingBabaIntegrationProvider).errorMessage;
    if (err != null && err.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    await _afterBillingBabaCatalogSync(context, ref);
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
  } on Object catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Resync failed: $e')),
    );
  }
}

class BillingBabaIntegrationScreen extends ConsumerWidget {
  const BillingBabaIntegrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(billingBabaIntegrationProvider);
    final notifier = ref.read(billingBabaIntegrationProvider.notifier);
    final r = context.r;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) return;
        if (state.step != BillingBabaIntegrationStep.dashboard) {
          notifier.cancelFlow();
        }
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Integrations'),
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        actions: [
          if (state.connected)
            IconButton(
              tooltip: 'Resync',
              onPressed: state.isBusy
                  ? null
                  : () => _resyncWithCatalogImport(context, ref, notifier),
              icon: Icon(LucideIcons.refreshCw, size: r.rw(20)),
            ),
        ],
      ),
      body: ListView(
        padding: r.screenPadding,
        children: [
          SizedBox(height: r.rh(8)),
          _Header(connected: state.connected),
          if (state.errorMessage != null && !state.connected) ...[
            SizedBox(height: r.rh(12)),
            _ErrorBanner(message: state.errorMessage!),
          ],
          SizedBox(height: r.rh(20)),
          if (state.connected)
            _ConnectedPanel(state: state, notifier: notifier)
          else
            _DisconnectedPanel(state: state, notifier: notifier),
        ],
      ),
    ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    const nazdikwalaOrange = Color(0xFFE85D04);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: r.rw(8),
          children: [
            AppLogo(size: r.sp(36)),
            Text(
              'Billing Baba POS',
              style: TextStyle(
                fontSize: r.sp(18),
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            if (!connected)
              Chip(
                label: const Text('Not linked'),
                labelStyle: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: r.sp(11),
                ),
                side: const BorderSide(color: AppColors.border),
                backgroundColor: AppColors.background,
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        SizedBox(height: r.rh(10)),
        Text(
          'Connect your store with Billing Baba to sync products, inventory, '
          'orders and invoices.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.45,
            fontSize: r.sp(13),
          ),
        ),
      ],
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.errorBg,
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.circleAlert, color: AppColors.error, size: r.rw(20)),
          SizedBox(width: r.rw(10)),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: AppColors.error,
                height: 1.4,
                fontSize: r.sp(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(16)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title.isNotEmpty) ...[
            Text(
              title,
              style: TextStyle(
                fontSize: r.sp(12),
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppColors.textSecondary,
              ),
            ),
            SizedBox(height: r.rh(14)),
          ],
          ...children,
        ],
      ),
    );
  }
}

class _DisconnectedPanel extends ConsumerWidget {
  const _DisconnectedPanel({
    required this.state,
    required this.notifier,
  });

  final BillingBabaIntegrationState state;
  final BillingBabaIntegrationNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = context.r;

    if (state.step == BillingBabaIntegrationStep.confirm &&
        state.preview != null) {
      return _ConfirmPanel(state: state, notifier: notifier);
    }

    if (state.step == BillingBabaIntegrationStep.chooseMethod) {
      return _SurfaceCard(
        title: 'PAIR WITH BILLING BABA',
        children: [
          const _StepRow(
            number: 1,
            text: 'On Billing Baba desktop: Settings → Gloxal → Connect.',
          ),
          SizedBox(height: r.rh(10)),
          const _StepRow(
            number: 2,
            text: 'Scan the QR code or enter the six-digit pairing code.',
          ),
          SizedBox(height: r.rh(18)),
          SizedBox(
            height: r.rh(50),
            child: FilledButton.icon(
              onPressed: state.isBusy
                  ? null
                  : () async {
                      final material = await Navigator.of(context).push<
                          BillingBabaPairingMaterial>(
                        MaterialPageRoute(
                          builder: (_) => const BillingBabaQrScannerScreen(),
                        ),
                      );
                      if (material != null && context.mounted) {
                        await notifier.previewFromMaterial(material);
                      }
                    },
              icon: Icon(LucideIcons.scanQrCode, size: r.rw(20)),
              label: const Text('Scan QR code'),
            ),
          ),
          SizedBox(height: r.rh(10)),
          SizedBox(
            height: r.rh(50),
            child: OutlinedButton(
              onPressed: state.isBusy
                  ? null
                  : () => _showCodeEntry(context, notifier),
              child: const Text('Enter 6-digit code'),
            ),
          ),
          SizedBox(height: r.rh(4)),
          TextButton(
            onPressed: notifier.cancelFlow,
            child: const Text('Cancel'),
          ),
        ],
      );
    }

    return _SurfaceCard(
      title: 'GET STARTED',
      children: [
        Text(
          'Connect to sync supported catalog and orders with Billing Baba.',
          style: TextStyle(
            color: AppColors.textSecondary,
            height: 1.4,
            fontSize: r.sp(14),
          ),
        ),
        SizedBox(height: r.rh(18)),
        SizedBox(
          height: r.rh(50),
          child: FilledButton(
            onPressed: state.isBusy ? null : notifier.startConnect,
            child: state.isBusy
                ? SizedBox(
                    height: r.rh(22),
                    width: r.rh(22),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Connect Billing Baba'),
          ),
        ),
      ],
    );
  }

  Future<void> _showCodeEntry(
    BuildContext context,
    BillingBabaIntegrationNotifier notifier,
  ) async {
    final r = context.r;
    final controller = TextEditingController();
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(r.rw(20))),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: r.rw(20),
            right: r.rw(20),
            top: r.rh(20),
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + r.rh(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Enter pairing code',
                style: TextStyle(
                  fontSize: r.sp(18),
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: r.rh(6)),
              Text(
                'Use the six-digit code shown on Billing Baba.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: r.sp(13),
                ),
              ),
              SizedBox(height: r.rh(14)),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: r.sp(28),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 8,
                ),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  hintText: '000000',
                  counterText: '',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(r.rw(12)),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
              SizedBox(height: r.rh(16)),
              SizedBox(
                height: r.rh(48),
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Continue'),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (submitted == true) {
      await notifier.previewFromSixDigitCode(controller.text);
    }
  }
}

class _ConfirmPanel extends ConsumerWidget {
  const _ConfirmPanel({
    required this.state,
    required this.notifier,
  });

  final BillingBabaIntegrationState state;
  final BillingBabaIntegrationNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preview = state.preview!;
    final vendorName =
        ref.watch(myVendorProvider).asData?.value?.name ?? 'Your store';
    final r = context.r;

    return _SurfaceCard(
      title: 'CONFIRM CONNECTION',
      children: [
        Container(
          padding: EdgeInsets.all(r.rw(14)),
          decoration: BoxDecoration(
            color: AppColors.infoBg,
            borderRadius: BorderRadius.circular(r.rw(12)),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.link2, color: AppColors.info, size: r.rw(20)),
              SizedBox(width: r.rw(10)),
              Expanded(
                child: Text(
                  'Review the businesses below, then confirm to link.',
                  style: TextStyle(fontSize: r.sp(13), height: 1.35),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: r.rh(16)),
        _IdentityCard(
          accent: AppColors.primary,
          label: 'Billing Baba',
          name: preview.businessDisplayName,
        ),
        SizedBox(height: r.rh(10)),
        _IdentityCard(
          accent: AppColors.brandOrange,
          label: 'Gloxal',
          name: vendorName,
        ),
        SizedBox(height: r.rh(18)),
        SizedBox(
          height: r.rh(50),
          child: FilledButton(
            onPressed: state.isBusy || state.completeInFlight
                ? null
                : () async {
                    await notifier.confirmAndConnect();
                    if (!context.mounted) return;
                    final linked = ref.read(billingBabaIntegrationProvider);
                    if (!linked.connected || linked.errorMessage != null) {
                      return;
                    }
                    await _afterBillingBabaCatalogSync(
                      context,
                      ref,
                      autoImportAll: true,
                    );
                  },
            child: state.isBusy
                ? SizedBox(
                    height: r.rh(22),
                    width: r.rh(22),
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Confirm & connect'),
          ),
        ),
        TextButton(
          onPressed: notifier.cancelFlow,
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({
    required this.accent,
    required this.label,
    required this.name,
  });

  final Color accent;
  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(r.rw(12)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: r.rw(4),
            height: r.rh(40),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(r.rw(4)),
            ),
          ),
          SizedBox(width: r.rw(12)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: r.sp(12),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: r.rh(4)),
                Text(
                  name,
                  style: TextStyle(
                    fontSize: r.sp(16),
                    fontWeight: FontWeight.w700,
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

class _ConnectedPanel extends ConsumerWidget {
  const _ConnectedPanel({
    required this.state,
    required this.notifier,
  });

  final BillingBabaIntegrationState state;
  final BillingBabaIntegrationNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = state.status;
    final r = context.r;
    final catalog = ref.watch(catalogProvider);
    final itemCount = catalog.asData?.value.length;
    final businessName = status?.displayBusinessName;
    final logoUrl = status?.billingBabaBusinessLogoUrl;
    final linkedAt = _parseIso(status?.linkedAt);
    final lastSync = _parseIso(status?.lastSyncAt);
    final healthy =
        status?.linkHealth == 'ok' && (status?.lastError?.isEmpty ?? true);
    final syncStatusLabel = healthy ? 'Healthy' : 'Needs attention';
    final displayName = businessName ??
        (state.isBusy ? 'Loading…' : 'Billing Baba business');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: EdgeInsets.all(r.rw(16)),
          decoration: BoxDecoration(
            color: AppColors.successBg.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(r.rw(18)),
            border: Border.all(
              color: AppColors.success.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(r.rw(14)),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(r.rw(16)),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _BillingBabaBusinessAvatar(logoUrl: logoUrl),
                    SizedBox(width: r.rw(14)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                LucideIcons.circleCheck,
                                color: AppColors.success,
                                size: r.rw(18),
                              ),
                              SizedBox(width: r.rw(6)),
                              Text(
                                'Linked & Active',
                                style: TextStyle(
                                  fontSize: r.sp(14),
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: r.rh(10)),
                          Text(
                            displayName,
                            style: TextStyle(
                              fontSize: r.sp(20),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: r.rh(4)),
                          Text(
                            businessName != null
                                ? 'BB Business • $businessName'
                                : 'BB Business',
                            style: TextStyle(
                              fontSize: r.sp(12),
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: r.rh(16)),
              IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricTile(
                        icon: LucideIcons.calendar,
                        label: 'Connected On',
                        value: _formatDate(linkedAt),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: AppColors.border,
                    ),
                    Expanded(
                      child: _MetricTile(
                        icon: LucideIcons.refreshCw,
                        label: 'Last Synced',
                        value: _formatLastSync(lastSync),
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      color: AppColors.border,
                    ),
                    Expanded(
                      child: _MetricTile(
                        icon: LucideIcons.activity,
                        label: 'Sync Status',
                        value: syncStatusLabel,
                        valueColor:
                            healthy ? AppColors.success : AppColors.warning,
                        showLiveDot: healthy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: r.rh(16)),
        Row(
          children: [
            Expanded(
              child: _SyncChip(
                icon: LucideIcons.box,
                label: 'Items',
                iconColor: const Color(0xFF2563EB),
                trailing: itemCount != null
                    ? Text(
                        _formatCount(itemCount),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: r.sp(14),
                        ),
                      )
                    : const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
              ),
            ),
            SizedBox(width: r.rw(8)),
            Expanded(
              child: _SyncChip(
                icon: LucideIcons.layers,
                label: 'Inventory',
                iconColor: const Color(0xFFEA580C),
                trailing: Icon(
                  LucideIcons.circleCheck,
                  size: r.rw(18),
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: r.rh(8)),
        Row(
          children: [
            Expanded(
              child: _SyncChip(
                icon: LucideIcons.tag,
                label: 'Pricing',
                iconColor: const Color(0xFF7C3AED),
                trailing: Icon(
                  LucideIcons.circleCheck,
                  size: r.rw(18),
                  color: AppColors.success,
                ),
              ),
            ),
            SizedBox(width: r.rw(8)),
            Expanded(
              child: _SyncChip(
                icon: LucideIcons.clipboardList,
                label: 'Orders',
                iconColor: const Color(0xFFDC2626),
                trailing: Icon(
                  LucideIcons.circleCheck,
                  size: r.rw(18),
                  color: AppColors.success,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: r.rh(20)),
        _AutoOutOfStockSetting(
          enabled: status?.autoMarkOutOfStockWhenZero ?? false,
          isBusy: state.isBusy,
          onChanged: notifier.setAutoMarkOutOfStockWhenZero,
        ),
        SizedBox(height: r.rh(16)),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: state.isBusy
                ? null
                : () async {
                    final ok = await notifier.pingPartner();
                    if (!context.mounted) return;
                    if (ok) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Connection to Billing Baba is working.'),
                        ),
                      );
                    }
                  },
            icon: const Icon(LucideIcons.activity),
            label: const Text('Test connection'),
          ),
        ),
        if (status?.vendorRotateEnabled == true) ...[
          SizedBox(height: r.rh(10)),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed:
                  state.isBusy ? null : () => _confirmRotate(context),
              icon: const Icon(LucideIcons.keyRound),
              label: const Text('Rotate credentials'),
            ),
          ),
        ],
        SizedBox(height: r.rh(12)),
        SizedBox(
          width: double.infinity,
          height: r.rh(52),
          child: OutlinedButton.icon(
            onPressed:
                state.isBusy ? null : () => _confirmDisconnect(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primary,
              side: BorderSide(color: AppColors.primary.withValues(alpha: 0.6)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(r.rw(28)),
              ),
            ),
            icon: const Icon(LucideIcons.unlink),
            label: const Text('Disconnect'),
          ),
        ),
      ],
    );
  }

  static DateTime? _parseIso(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  static String _formatLastSync(DateTime? dt) {
    if (dt == null) return 'Not yet';
    final local = dt.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      final h = local.hour.toString().padLeft(2, '0');
      final m = local.minute.toString().padLeft(2, '0');
      return 'Today, $h:$m';
    }
    return _formatDate(local);
  }

  static String _formatCount(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final fromEnd = s.length - i - 1;
      if (fromEnd > 0 && fromEnd % 3 == 0) buf.write(',');
    }
    return buf.toString();
  }

  Future<void> _confirmRotate(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rotate partner credentials?'),
        content: const Text(
          'This updates only Nazdikwala\'s inbound verification for Billing Baba '
          'traffic. Billing Baba must receive the new secret separately (or rotate '
          'on the Billing Baba side). Otherwise Billing Baba → Nazdikwala webhooks '
          'may be rejected after the 24-hour grace window.\n\n'
          'Outbound calls from Nazdikwala to Billing Baba keep the existing outbound '
          'secret until both sides coordinate.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Rotate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final result = await notifier.rotateCredentials();
    if (!context.mounted || result == null) return;
    final grace = DateTime.tryParse(result.graceExpiresAt);
    final graceLabel = grace != null
        ? grace.toLocal().toString()
        : result.graceExpiresAt;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Credentials rotated'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Grace window ends: $graceLabel'),
              const SizedBox(height: 12),
              const Text(
                'Share the new secret with Billing Baba operators if they must sign '
                'inbound traffic to Nazdikwala. This dialog will not show the secret again.',
              ),
              if (result.partnerSecret != null) ...[
                const SizedBox(height: 16),
                const Text('One-time partner secret'),
                const SizedBox(height: 8),
                SelectableText(result.partnerSecret!),
              ],
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDisconnect(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect Billing Baba?'),
        content: const Text(
          'Your store will stop syncing with Billing Baba until you pair again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await notifier.disconnect();
    }
  }
}

class _BillingBabaBusinessAvatar extends StatelessWidget {
  const _BillingBabaBusinessAvatar({this.logoUrl});

  final String? logoUrl;

  static const _navy = Color(0xFF0F172A);

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final url = logoUrl?.trim();
    return Container(
      width: r.rw(56),
      height: r.rw(56),
      decoration: BoxDecoration(
        color: _navy,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: url != null && url.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, _) => const Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (_, _, _) => _fallback(context),
            )
          : _fallback(context),
    );
  }

  Widget _fallback(BuildContext context) {
    final r = context.r;
    return ColoredBox(
      color: _navy,
      child: Center(
        child: Text(
          'B',
          style: TextStyle(
            color: Colors.white,
            fontSize: r.sp(18),
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.showLiveDot = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final bool showLiveDot;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: r.rw(4)),
      child: Column(
        children: [
          Icon(icon, size: r.rw(18), color: AppColors.success),
          SizedBox(height: r.rh(6)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: r.sp(10),
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: r.rh(4)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (showLiveDot) ...[
                Container(
                  width: r.rw(6),
                  height: r.rw(6),
                  decoration: const BoxDecoration(
                    color: AppColors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: r.rw(4)),
              ],
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: r.sp(11),
                    fontWeight: FontWeight.w800,
                    color: valueColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SyncChip extends StatelessWidget {
  const _SyncChip({
    required this.icon,
    required this.label,
    required this.iconColor,
    required this.trailing,
  });

  final IconData icon;
  final String label;
  final Color iconColor;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: r.rw(10),
        vertical: r.rh(12),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: r.rw(18), color: iconColor),
              const Spacer(),
              trailing,
            ],
          ),
          SizedBox(height: r.rh(8)),
          Text(
            label,
            style: TextStyle(
              fontSize: r.sp(12),
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AutoOutOfStockSetting extends StatelessWidget {
  const _AutoOutOfStockSetting({
    required this.enabled,
    required this.isBusy,
    required this.onChanged,
  });

  final bool enabled;
  final bool isBusy;
  final Future<void> Function(bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Container(
      padding: EdgeInsets.all(r.rw(14)),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(r.rw(14)),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mark out of stock at zero',
                  style: TextStyle(
                    fontSize: r.sp(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: r.rh(6)),
                Text(
                  'When enabled, items synced from Billing Baba are marked '
                  'out of stock on Gloxal when available quantity reaches zero, '
                  'and back in stock when quantity is restored.',
                  style: TextStyle(
                    fontSize: r.sp(13),
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: enabled,
            onChanged: isBusy ? null : (next) => onChanged(next),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: r.rw(14),
          backgroundColor: AppColors.pendingBg,
          child: Text(
            '$number',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: r.sp(12),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(width: r.rw(10)),
        Expanded(
          child: Text(
            text,
            style: TextStyle(height: 1.4, fontSize: r.sp(14)),
          ),
        ),
      ],
    );
  }
}
