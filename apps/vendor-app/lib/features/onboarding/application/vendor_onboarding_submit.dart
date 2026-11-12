import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show ProviderListenable, ProviderOrFamily;

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/media_upload_service.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../store/domain/operating_hours.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../application/shop_location_provider.dart';
import '../data/vendor_branding_local_store.dart';

export '../data/vendor_branding_local_store.dart' show VendorBrandingSlot;
import '../domain/shop_location.dart';
import '../domain/vendor_business_category.dart';
import 'vendor_onboarding_provider.dart';

int _weekdayToBackendDay(Weekday day) {
  final index = Weekday.values.indexOf(day);
  return (index + 1) % 7;
}

String _minutesTo24Hour(int minutes) {
  final hours = (minutes ~/ 60) % 24;
  final mins = minutes % 60;
  return '${hours.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}';
}

Map<String, dynamic> buildVendorCreatePayload({
  required VendorOnboardingDraft draft,
  required ShopLocation? location,
  String? coverImageUrl,
  String? imageUrl,
  String? upiQrUrl,
}) {
  final hours = draft.operatingHours;
  final openDay = hours?.days.firstWhere(
    (day) => !day.isClosed,
    orElse: () => hours.days.first,
  );

  return {
    'name': draft.shopName!.trim(),
    if (location != null) ...{
      'latitude': location.latitude,
      'longitude': location.longitude,
      'locality': location.areaLabel,
      'address': location.areaLabel,
    },
    if (draft.categoryId != null) 'categorySlug': draft.categoryId,
    if (draft.customCategoryLabel != null)
      'customCategoryLabel': draft.customCategoryLabel,
    if (draft.vertical != null)
      'vendorKind': draft.vertical == BusinessCategory.services
          ? 'SERVICE_PROVIDER'
          : 'SHOP',
    'supportsDelivery': draft.supportsDelivery,
    'deliveryFee': draft.deliveryFee,
    'supportsBooking': draft.supportsBooking,
    if (draft.upiId != null) 'upiId': draft.upiId,
    'upiQrUrl': ?upiQrUrl,
    if (draft.fssaiLicense != null) 'fssaiLicense': draft.fssaiLicense,
    'coverImageUrl': ?coverImageUrl,
    'imageUrl': ?imageUrl,
    if (openDay != null) ...{
      'openTime': _minutesTo24Hour(openDay.openMinutes),
      'closeTime': _minutesTo24Hour(openDay.closeMinutes),
    },
    if (hours != null)
      'operatingHours': [
        for (final day in hours.days)
          {
            'dayOfWeek': _weekdayToBackendDay(day.day),
            'opensAt': _minutesTo24Hour(day.openMinutes),
            'closesAt': _minutesTo24Hour(day.closeMinutes),
            'isClosed': day.isClosed,
          },
      ],
  };
}

Future<VendorBrandingPaths> persistOnboardingBrandingPaths(
  WidgetRef ref,
  VendorOnboardingDraft draft,
) {
  return ref
      .read(vendorBrandingLocalStoreProvider)
      .persistDurable(
        VendorBrandingPaths(
          coverImagePath: draft.coverImagePath,
          profileImagePath: draft.profileImagePath,
        ),
      );
}

Future<({String? coverImageUrl, String? imageUrl, String? upiQrUrl})>
    uploadOnboardingBranding(
  WidgetRef ref,
  VendorOnboardingDraft draft,
) async {
  if (!AppConfig.useApi) {
    return (coverImageUrl: null, imageUrl: null, upiQrUrl: null);
  }
  if (ref.read(apiAvailabilityProvider).isUnreachable) {
    return (coverImageUrl: null, imageUrl: null, upiQrUrl: null);
  }

  final uploader = ref.read(mediaUploadServiceProvider);

  Future<String?> tryUpload(String? path, String purpose) async {
    if (path == null || path.isEmpty || !await File(path).exists()) {
      return null;
    }
    try {
      return await uploader.uploadImageFile(filePath: path, purpose: purpose);
    } on Object {
      return null;
    }
  }

  final coverImageUrl = await tryUpload(
    draft.coverImagePath,
    'vendor_banner',
  );
  final imageUrl = await tryUpload(draft.profileImagePath, 'profile_image');
  final upiQrUrl = await tryUpload(draft.upiQrPath, 'upi_qr');

  return (coverImageUrl: coverImageUrl, imageUrl: imageUrl, upiQrUrl: upiQrUrl);
}

/// Uploads any locally saved branding files and patches the vendor profile.
Future<void> syncPendingVendorBranding(Ref ref) => _syncPendingVendorBrandingCore(
      read: ref.read,
      invalidate: ref.invalidate,
    );

/// Widget-layer entry point ([WidgetRef] is not assignable to [Ref] in Riverpod 3).
Future<void> syncPendingVendorBrandingFromWidget(WidgetRef ref) =>
    _syncPendingVendorBrandingCore(
      read: ref.read,
      invalidate: ref.invalidate,
    );

Future<void> _syncPendingVendorBrandingCore({
  required StateT Function<StateT>(ProviderListenable<StateT> provider) read,
  required void Function(ProviderOrFamily provider, {bool asReload})
      invalidate,
}) async {
  if (!AppConfig.useApi) return;
  if (read(apiAvailabilityProvider).isUnreachable) return;

  final localStore = read(vendorBrandingLocalStoreProvider);
  final state = await localStore.readState();
  if (state.isEmpty) return;

  var profile = read(myVendorProvider).asData?.value;
  profile ??= await read(vendorRepositoryProvider).tryGetMyVendor();
  if (profile == null) return;

  final coverEmpty =
      profile.coverImageUrl == null || profile.coverImageUrl!.isEmpty;
  final profileEmpty = profile.imageUrl == null || profile.imageUrl!.isEmpty;
  final wantsCover = state.coverPendingUpload ||
      (coverEmpty && state.coverImagePath != null);
  final wantsProfile = state.profilePendingUpload ||
      (profileEmpty && state.profileImagePath != null);
  if (!wantsCover && !wantsProfile) return;

  final uploader = read(mediaUploadServiceProvider);
  final body = <String, dynamic>{};
  var syncedCover = false;
  var syncedProfile = false;

  try {
    if (wantsCover) {
      final path = state.coverImagePath!;
      if (await File(path).exists()) {
        body['coverImageUrl'] = await uploader.uploadImageFile(
          filePath: path,
          purpose: 'vendor_banner',
        );
        syncedCover = true;
      }
    }

    if (wantsProfile) {
      final path = state.profileImagePath!;
      if (await File(path).exists()) {
        body['imageUrl'] = await uploader.uploadImageFile(
          filePath: path,
          purpose: 'profile_image',
        );
        syncedProfile = true;
      }
    }

    if (body.isEmpty) return;

    await read(vendorProfileProvider.notifier).updateProfile(body);
    if (syncedCover) await localStore.markSlotSynced(VendorBrandingSlot.cover);
    if (syncedProfile) {
      await localStore.markSlotSynced(VendorBrandingSlot.profile);
    }
    invalidate(myVendorProvider);
    invalidate(vendorBrandingPathsProvider);
  } on Object {
    // Keep pending flags; a later resume or connectivity change retries sync.
  }
}

/// Re-runs [syncPendingVendorBranding] when the API becomes reachable again.
final vendorBrandingSyncProvider = Provider<void>((ref) {
  if (!AppConfig.useApi) return;

  final availability = ref.watch(apiAvailabilityProvider);

  void scheduleSync() {
    if (!availability.isUnreachable) {
      unawaited(syncPendingVendorBranding(ref));
    }
  }

  scheduleSync();

  availability.addListener(scheduleSync);
  ref.onDispose(() => availability.removeListener(scheduleSync));
});

/// Persists a replacement banner/profile photo and patches the vendor profile.
Future<({VendorBrandingPaths paths, bool uploaded})> saveVendorBrandingImage(
  WidgetRef ref, {
  required VendorBrandingSlot slot,
  required String filePath,
}) async {
  final localStore = ref.read(vendorBrandingLocalStoreProvider);
  final persisted = await localStore.persistDurable(switch (slot) {
    VendorBrandingSlot.cover => VendorBrandingPaths(coverImagePath: filePath),
    VendorBrandingSlot.profile => VendorBrandingPaths(
      profileImagePath: filePath,
    ),
  });
  ref.invalidate(vendorBrandingPathsProvider);

  if (!AppConfig.useApi) {
    return (paths: persisted, uploaded: false);
  }

  final persistedPath = slot == VendorBrandingSlot.cover
      ? persisted.coverImagePath
      : persisted.profileImagePath;
  if (persistedPath == null || !await File(persistedPath).exists()) {
    return (paths: persisted, uploaded: false);
  }

  if (ref.read(apiAvailabilityProvider).isUnreachable) {
    await localStore.markSlotPending(slot);
    ref.invalidate(vendorBrandingPathsProvider);
    return (paths: persisted, uploaded: false);
  }

  try {
    final url = await ref
        .read(mediaUploadServiceProvider)
        .uploadImageFile(
          filePath: persistedPath,
          purpose: slot == VendorBrandingSlot.cover
              ? 'vendor_banner'
              : 'profile_image',
        );
    await ref
        .read(vendorProfileProvider.notifier)
        .updateProfile(
          slot == VendorBrandingSlot.cover
              ? {'coverImageUrl': url}
              : {'imageUrl': url},
        );
    await localStore.markSlotSynced(slot);
    ref.invalidate(myVendorProvider);
    ref.invalidate(vendorBrandingPathsProvider);
    return (paths: persisted, uploaded: true);
  } on Object {
    await localStore.markSlotPending(slot);
    ref.invalidate(vendorBrandingPathsProvider);
    return (paths: persisted, uploaded: false);
  }
}

Future<void> createOnboardingCatalogProducts(
  WidgetRef ref,
  VendorOnboardingDraft draft,
) async {
  if (!AppConfig.useApi || draft.selectedCatalogItems.isEmpty) return;

  final repository = ref.read(catalogRepositoryProvider);
  if (draft.vertical == BusinessCategory.services) {
    for (final item in draft.selectedCatalogItems) {
      await repository.createService(item.toServiceCreateBody());
    }
    return;
  }

  for (final item in draft.selectedCatalogItems) {
    await repository.createProduct(item.toProductCreateBody());
  }
  ref.invalidate(catalogProvider);
}

Future<Map<String, dynamic>> submitVendorOnboarding(WidgetRef ref) async {
  final draft = ref.read(vendorOnboardingDraftProvider);
  final shopName = draft.shopName?.trim() ?? '';
  if (shopName.isEmpty) {
    throw StateError('Shop name is required before launch.');
  }
  final location = ref.read(shopLocationProvider).location;
  if (location == null) {
    throw StateError('Shop location is required before launch.');
  }

  final paths = await persistOnboardingBrandingPaths(ref, draft);
  final uploadDraft = draft.copyWith(
    coverImagePath: paths.coverImagePath ?? draft.coverImagePath,
    profileImagePath: paths.profileImagePath ?? draft.profileImagePath,
  );
  ref.read(vendorOnboardingDraftProvider.notifier).update((_) => uploadDraft);
  final branding = await uploadOnboardingBranding(ref, uploadDraft);
  final payload = buildVendorCreatePayload(
    draft: uploadDraft,
    location: location,
    coverImageUrl: branding.coverImageUrl,
    imageUrl: branding.imageUrl,
    upiQrUrl: branding.upiQrUrl,
  );

  if (!AppConfig.useApi) {
    return {
      'id': 'preview-vendor',
      'name': payload['name'],
      'isVerified': false,
      'verificationStatus': 'PENDING',
    };
  }

  final localStore = ref.read(vendorBrandingLocalStoreProvider);
  try {
    final created = await ref
        .read(vendorOnboardingRepositoryProvider)
        .createVendor(payload);
    await ref.read(vendorProfileLocalStoreProvider).saveProfileFromApi(created);
    await createOnboardingCatalogProducts(ref, uploadDraft);
    await localStore.save(paths);
    if (branding.coverImageUrl != null) {
      await localStore.markSlotSynced(VendorBrandingSlot.cover);
    }
    if (branding.imageUrl != null) {
      await localStore.markSlotSynced(VendorBrandingSlot.profile);
    }
    ref.invalidate(vendorBrandingPathsProvider);
    return created;
  } on Object catch (error) {
    final message = error.toString();
    if (message.contains('already exists') ||
        message.contains('Vendor profile already exists')) {
      await syncPendingVendorBrandingFromWidget(ref);
      rethrow;
    }
    rethrow;
  }
}
