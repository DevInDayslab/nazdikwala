import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../data/billing_baba_integration_repository.dart';
import '../domain/billing_baba_pairing_parser.dart';

enum BillingBabaIntegrationStep {
  dashboard,
  chooseMethod,
  confirm,
}

class BillingBabaIntegrationState {
  const BillingBabaIntegrationState({
    this.step = BillingBabaIntegrationStep.dashboard,
    this.status,
    this.preview,
    this.isBusy = false,
    this.errorMessage,
    this.completeInFlight = false,
  });

  final BillingBabaIntegrationStep step;
  final BillingBabaIntegrationStatus? status;
  final BillingBabaLinkPreview? preview;
  final bool isBusy;
  final String? errorMessage;
  final bool completeInFlight;

  bool get connected => status?.connected == true;

  BillingBabaIntegrationState copyWith({
    BillingBabaIntegrationStep? step,
    BillingBabaIntegrationStatus? status,
    BillingBabaLinkPreview? preview,
    bool clearPreview = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
    bool? completeInFlight,
  }) {
    return BillingBabaIntegrationState(
      step: step ?? this.step,
      status: status ?? this.status,
      preview: clearPreview ? null : (preview ?? this.preview),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      completeInFlight: completeInFlight ?? this.completeInFlight,
    );
  }
}

class BillingBabaIntegrationNotifier extends Notifier<BillingBabaIntegrationState> {
  int _pairingEpoch = 0;
  Timer? _connectedStatusPoll;

  static const _connectedPollInterval = Duration(seconds: 12);

  @override
  BillingBabaIntegrationState build() {
    ref.onDispose(() {
      _connectedStatusPoll?.cancel();
      _connectedStatusPoll = null;
    });
    _ensureConnectedStatusPoll();
    Future.microtask(() => refresh(silent: true));
    return const BillingBabaIntegrationState();
  }

  void _ensureConnectedStatusPoll() {
    if (_connectedStatusPoll != null) return;
    _connectedStatusPoll = Timer.periodic(_connectedPollInterval, (_) {
      if (!state.connected ||
          state.completeInFlight ||
          state.step != BillingBabaIntegrationStep.dashboard) {
        return;
      }
      unawaited(refresh(silent: true));
    });
  }

  bool _pairingCancelled(int epoch) => epoch != _pairingEpoch;

  BillingBabaIntegrationRepository get _repo =>
      ref.read(billingBabaIntegrationRepositoryProvider);

  Future<void> refresh({bool silent = false}) async {
    if (state.completeInFlight) return;
    final epoch = _pairingEpoch;
    if (!silent && !state.isBusy) {
      state = state.copyWith(isBusy: true, clearError: true);
    }
    try {
      final status = await _repo.getStatus();
      if (_pairingCancelled(epoch)) return;
      final disconnectedWhilePairing =
          !status.connected &&
          state.step != BillingBabaIntegrationStep.dashboard;
      state = state.copyWith(
        status: status,
        isBusy: false,
        step: status.connected || disconnectedWhilePairing
            ? BillingBabaIntegrationStep.dashboard
            : state.step,
        clearPreview: status.connected || disconnectedWhilePairing,
        clearError: status.connected,
      );
    } on Object catch (e) {
      if (_pairingCancelled(epoch)) return;
      if (silent) return;
      state = state.copyWith(
        isBusy: false,
        errorMessage: _message(e),
      );
    }
  }

  Future<void> resync() async {
    if (!state.connected) {
      await refresh();
      return;
    }
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final status = await _repo.resync();
      state = state.copyWith(
        status: status,
        isBusy: false,
        clearError: true,
      );
    } on Object catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: _message(e));
    }
  }

  void startConnect() {
    _pairingEpoch++;
    state = state.copyWith(
      step: BillingBabaIntegrationStep.chooseMethod,
      clearError: true,
      clearPreview: true,
      isBusy: false,
      completeInFlight: false,
    );
  }

  void cancelFlow() {
    _pairingEpoch++;
    state = state.copyWith(
      step: BillingBabaIntegrationStep.dashboard,
      clearPreview: true,
      clearError: true,
      isBusy: false,
      completeInFlight: false,
    );
  }

  Future<void> previewFromMaterial(BillingBabaPairingMaterial material) async {
    if (material.challengeCode == null || material.challengeCode!.length != 6) {
      state = state.copyWith(errorMessage: 'Enter a valid six-digit pairing code.');
      return;
    }
    final epoch = _pairingEpoch;
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final preview = await _repo.linkPreview(
        linkChallengeId: material.linkChallengeId,
        challengeCode: material.challengeCode,
      );
      if (_pairingCancelled(epoch)) return;
      final resolvedCode =
          preview.challengeCode.isNotEmpty
              ? preview.challengeCode
              : material.challengeCode!;
      state = state.copyWith(
        isBusy: false,
        preview: BillingBabaLinkPreview(
          linkChallengeId: preview.linkChallengeId,
          challengeCode: resolvedCode,
          businessDisplayName: preview.businessDisplayName,
          billingBabaBusinessId: preview.billingBabaBusinessId,
          expiresAt: preview.expiresAt,
        ),
        step: BillingBabaIntegrationStep.confirm,
      );
    } on Object catch (e) {
      if (_pairingCancelled(epoch)) return;
      state = state.copyWith(isBusy: false, errorMessage: _message(e));
    }
  }

  Future<void> previewFromSixDigitCode(String raw) async {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 6) {
      state = state.copyWith(errorMessage: 'Code must be exactly six digits.');
      return;
    }
    await previewFromMaterial(BillingBabaPairingMaterial(challengeCode: digits));
  }

  Future<void> confirmAndConnect() async {
    final preview = state.preview;
    if (preview == null || state.completeInFlight) return;
    final epoch = _pairingEpoch;
    state = state.copyWith(completeInFlight: true, isBusy: true, clearError: true);
    try {
      await _repo.completeLink(
        linkChallengeId: preview.linkChallengeId,
        challengeCode: preview.challengeCode,
      );
      if (_pairingCancelled(epoch)) return;
      await _refreshAfterSuccessfulLink(epoch);
      if (_pairingCancelled(epoch)) return;
      state = state.copyWith(
        completeInFlight: false,
        isBusy: false,
        step: BillingBabaIntegrationStep.dashboard,
        clearPreview: true,
      );
    } on Object catch (e) {
      if (_pairingCancelled(epoch)) return;
      state = state.copyWith(
        completeInFlight: false,
        isBusy: false,
        errorMessage: _message(e),
      );
    }
  }

  Future<void> _refreshAfterSuccessfulLink(int epoch) async {
    try {
      final status = await _repo.getStatus();
      if (_pairingCancelled(epoch)) return;
      state = state.copyWith(
        status: status,
        clearPreview: true,
        clearError: status.connected,
      );
    } on Object catch (e) {
      if (_pairingCancelled(epoch)) return;
      state = state.copyWith(errorMessage: _message(e));
    }
  }

  Future<void> disconnect() async {
    state = state.copyWith(isBusy: true, clearError: true);
    state = state.copyWith(
      step: BillingBabaIntegrationStep.dashboard,
      status: const BillingBabaIntegrationStatus(connected: false),
      clearPreview: true,
      clearError: true,
    );
    try {
      await _repo.disconnect();
      state = state.copyWith(isBusy: false);
      unawaited(refresh());
    } on Object catch (e) {
      final text = _message(e);
      if (text.toLowerCase().contains('not connected')) {
        state = state.copyWith(
          status: const BillingBabaIntegrationStatus(connected: false),
          isBusy: false,
          clearError: true,
        );
        return;
      }
      state = state.copyWith(isBusy: false, errorMessage: text);
    }
  }

  Future<bool> pingPartner() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _repo.pingPartner();
      state = state.copyWith(isBusy: false);
      return true;
    } on Object catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: _pingMessage(e));
      return false;
    }
  }

  Future<BillingBabaCredentialsRotateResult?> rotateCredentials() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final result = await _repo.rotateCredentials();
      state = state.copyWith(isBusy: false);
      return result;
    } on Object catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: _message(e));
      return null;
    }
  }

  Future<void> reconnect() async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _repo.reconnect();
      await refresh();
    } on Object catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: _message(e));
    }
  }

  Future<void> setAutoMarkOutOfStockWhenZero(bool enabled) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      await _repo.patchSettings(autoMarkOutOfStockWhenZero: enabled);
      await refresh();
      state = state.copyWith(isBusy: false);
    } on Object catch (e) {
      state = state.copyWith(isBusy: false, errorMessage: _message(e));
    }
  }

  String _pingMessage(Object e) {
    final code = e is ApiException ? e.code : null;
    switch (code) {
      case 'BILLING_BABA_PEER_UNREACHABLE':
        return 'Billing Baba is unreachable. Check your connection and try again.';
      case 'BILLING_BABA_PEER_NOT_READY':
        return 'Billing Baba integration is not ready yet (endpoint missing).';
      case 'BILLING_BABA_PEER_CREDENTIALS_REJECTED':
        return 'Billing Baba rejected the connection credentials.';
    }
    return _message(e);
  }

  String _message(Object e) {
    if (e is ApiException && e.code == 'BILLING_BABA_VENDOR_ROTATE_DISABLED') {
      return 'Credential rotation is not enabled on this server.';
    }
    final text = e.toString();
    if (text.contains('401') || text.toLowerCase().contains('invalid')) {
      return 'Invalid or expired pairing code. Generate a new code on Billing Baba.';
    }
    if (text.contains('409')) {
      return 'This integration is already connected.';
    }
    if (text.contains('503') ||
        text.toLowerCase().contains('not configured') ||
        text.contains('INTEGRATION_NOT_CONFIGURED')) {
      return 'Billing Baba pairing is not configured on the Gloxal server yet. '
          'Integration platform secrets need to be provisioned in production.';
    }
    if (text.contains('Internal Server Error') || text.contains('500')) {
      return 'Billing Baba pairing failed on the server (often missing platform '
          'signing secrets or a Billing Baba API misconfiguration). Try again after '
          'ops fixes Railway integration env/DB seeding.';
    }
    if (text.toLowerCase().contains('an unexpected error occurred')) {
      return 'Billing Baba returned a server error while loading your catalog. '
          'Deploy the latest Billing Baba API (GET catalog/items fix), then tap Resync again.';
    }
    if (text.contains('BILLING_BABA_CATALOG_ERROR') ||
        text.contains('Billing Baba catalog API failed')) {
      return text.replaceFirst('ApiException: ', '');
    }
    return text.replaceFirst('ApiException: ', '').replaceFirst('Exception: ', '');
  }
}

final billingBabaIntegrationProvider =
    NotifierProvider<BillingBabaIntegrationNotifier, BillingBabaIntegrationState>(
  BillingBabaIntegrationNotifier.new,
);
