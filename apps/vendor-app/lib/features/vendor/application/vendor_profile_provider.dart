import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../store/domain/operating_hours.dart';
import '../data/vendor_profile_local_store.dart';
import '../data/vendor_repository_impl.dart';
import '../domain/vendor_profile.dart';

final vendorRepositoryProvider = Provider<VendorRepositoryImpl>(
  (ref) => VendorRepositoryImpl(ref.watch(apiClientProvider)),
);

final myVendorProvider = FutureProvider<VendorProfile?>((ref) async {
  final token = await ref.watch(tokenStorageProvider).getAccessToken();
  if (token == null || token.isEmpty) return null;
  if (!AppConfig.useApi) {
    return VendorProfile.preview();
  }

  final localStore = ref.watch(vendorProfileLocalStoreProvider);
  try {
    final profile = await ref.watch(vendorRepositoryProvider).getMyVendor();
    await localStore.saveProfile(profile);
    return profile;
  } on Object {
    return localStore.loadProfile();
  }
});

final vendorIdProvider = Provider<String?>((ref) {
  return ref.watch(myVendorProvider).asData?.value?.id;
});

class VendorProfileNotifier extends AsyncNotifier<VendorProfile?> {
  @override
  Future<VendorProfile?> build() async {
    return ref.watch(myVendorProvider.future);
  }

  Future<VendorProfile> updateProfile(Map<String, dynamic> body) async {
    final updated = await ref.read(vendorRepositoryProvider).updateProfile(body);
    state = AsyncData(updated);
    ref.invalidate(myVendorProvider);
    return updated;
  }

  Future<VendorProfile> setStatus(String status) async {
    final current = state.asData?.value;
    if (current != null && AppConfig.useApi) {
      state = AsyncData(
        current.copyWith(
          operationalStatus: status,
          isOpen: status == 'OPEN',
        ),
      );
    }
    try {
      final updated = await ref.read(vendorRepositoryProvider).updateStatus(
            operationalStatus: status,
          );
      state = AsyncData(updated);
      ref.invalidate(myVendorProvider);
      return updated;
    } on Object {
      if (current != null) state = AsyncData(current);
      rethrow;
    }
  }

  Future<VendorProfile> setOnline(bool online) =>
      setStatus(online ? 'OPEN' : 'CLOSED');

  Future<VendorProfile> saveOperatingHours(OperatingHoursConfig config) async {
    if (!AppConfig.useApi) {
      return state.asData?.value ?? VendorProfile.preview();
    }
    final updated =
        await ref.read(vendorRepositoryProvider).updateOperatingHours(config);
    state = AsyncData(updated);
    ref.invalidate(myVendorProvider);
    return updated;
  }

  Future<VendorProfile> updatePaymentProfile(Map<String, dynamic> body) async {
    final updated =
        await ref.read(vendorRepositoryProvider).updatePaymentProfile(body);
    state = AsyncData(updated);
    ref.invalidate(myVendorProvider);
    return updated;
  }

  Future<VendorProfile> savePaymentFulfillment({
    required bool supportsDelivery,
    required bool supportsBooking,
    required int deliveryFeeRupees,
    required String upiId,
    String? upiQrUrl,
    bool clearUpiQr = false,
  }) async {
    if (!AppConfig.useApi) {
      return state.asData?.value ?? VendorProfile.preview();
    }
    await ref.read(vendorRepositoryProvider).updateProfile({
      'supportsDelivery': supportsDelivery,
      'supportsBooking': supportsBooking,
      'deliveryFee': deliveryFeeRupees,
    });
    final updated = await ref.read(vendorRepositoryProvider).updatePaymentProfile({
      'paymentFlow': 'DIRECT_UPI',
      'upiId': upiId,
      if (clearUpiQr) 'upiQrUrl': null,
      if (!clearUpiQr && upiQrUrl != null) 'upiQrUrl': upiQrUrl,
    });
    state = AsyncData(updated);
    ref.invalidate(myVendorProvider);
    return updated;
  }

  Future<VendorProfile> setLateNightClearance(bool enabled) async {
    if (!AppConfig.useApi) {
      final preview = state.asData?.value ?? VendorProfile.preview();
      state = AsyncData(preview);
      return preview;
    }
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(current.copyWith(isLateNight: enabled));
    }
    try {
      final updated = await ref.read(vendorRepositoryProvider).updateProfile({
        'isLateNight': enabled,
      });
      state = AsyncData(updated);
      ref.invalidate(myVendorProvider);
      return updated;
    } on Object {
      if (current != null) state = AsyncData(current);
      rethrow;
    }
  }
}

final vendorProfileProvider =
    AsyncNotifierProvider<VendorProfileNotifier, VendorProfile?>(
  VendorProfileNotifier.new,
);
