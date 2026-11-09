import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../vendor/application/vendor_profile_provider.dart';
import '../application/billing_baba_integration_provider.dart';
import '../domain/billing_baba_pairing_parser.dart';
import 'billing_baba_qr_scanner_screen.dart';

class BillingBabaIntegrationScreen extends ConsumerWidget {
  const BillingBabaIntegrationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(billingBabaIntegrationProvider);
    final notifier = ref.read(billingBabaIntegrationProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Billing Baba'),
        backgroundColor: AppColors.surface,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Row(
            children: [
              AppLogo(fontSize: 22),
              SizedBox(width: 8),
              Text(
                'Billing Baba POS',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Sync your Nazdikwala vendor store with your Billing Baba business.',
            style: TextStyle(color: AppColors.textSecondary, height: 1.4),
          ),
          if (state.errorMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              state.errorMessage!,
              style: const TextStyle(color: AppColors.error),
            ),
          ],
          const SizedBox(height: 24),
          if (state.connected)
            _ConnectedPanel(state: state, notifier: notifier)
          else
            _DisconnectedPanel(state: state, notifier: notifier),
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
    if (state.step == BillingBabaIntegrationStep.confirm &&
        state.preview != null) {
      return _ConfirmPanel(state: state, notifier: notifier);
    }

    if (state.step == BillingBabaIntegrationStep.chooseMethod) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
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
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Scan QR code'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: state.isBusy
                ? null
                : () => _showCodeEntry(context, notifier),
            child: const Text('Enter 6-digit code'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: notifier.cancelFlow,
            child: const Text('Cancel'),
          ),
        ],
      );
    }

    return FilledButton(
      onPressed:
          state.isBusy ? null : notifier.startConnect,
      child: state.isBusy
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Text('Connect Billing Baba'),
    );
  }

  Future<void> _showCodeEntry(
    BuildContext context,
    BillingBabaIntegrationNotifier notifier,
  ) async {
    final controller = TextEditingController();
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Enter pairing code',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: '123456',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Continue'),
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
        ref.watch(myVendorProvider).asData?.value?.name ?? 'Your Nazdikwala store';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Confirm connection',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        _IdentityRow(
          label: 'Billing Baba',
          name: preview.businessDisplayName,
        ),
        const SizedBox(height: 12),
        _IdentityRow(label: 'Nazdikwala', name: vendorName),
        const SizedBox(height: 16),
        const Text(
          'These two accounts will be connected. Inventory and order sync will '
          'use this pairing.',
          style: TextStyle(height: 1.4),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: state.isBusy || state.completeInFlight
              ? null
              : notifier.confirmAndConnect,
          child: state.isBusy
              ? const SizedBox(
                  height: 22,
                  width: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Confirm & connect'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: state.isBusy ? null : notifier.cancelFlow,
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class _IdentityRow extends StatelessWidget {
  const _IdentityRow({required this.label, required this.name});

  final String label;
  final String name;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          name,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _ConnectedPanel extends StatelessWidget {
  const _ConnectedPanel({
    required this.state,
    required this.notifier,
  });

  final BillingBabaIntegrationState state;
  final BillingBabaIntegrationNotifier notifier;

  @override
  Widget build(BuildContext context) {
    final status = state.status;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              'Connected',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        if (status?.billingBabaBusinessId != null) ...[
          const SizedBox(height: 12),
          Text('Billing Baba business: ${status!.billingBabaBusinessId}'),
        ],
        if (status?.linkHealth != null) ...[
          const SizedBox(height: 8),
          Text('Link health: ${status!.linkHealth}'),
        ],
        if (status?.lastSyncAt != null) ...[
          const SizedBox(height: 8),
          Text('Last sync: ${status!.lastSyncAt}'),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          children: [
            if (status?.status == 'DISCONNECTED')
              FilledButton(
                onPressed: state.isBusy ? null : notifier.reconnect,
                child: const Text('Reconnect'),
              ),
            OutlinedButton(
              onPressed: state.isBusy ? null : notifier.disconnect,
              child: const Text('Disconnect'),
            ),
          ],
        ),
      ],
    );
  }
}
