import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/media_upload_service.dart';
import '../../catalog/application/catalog_provider.dart';
import '../../store/domain/operating_hours.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../../vendor/data/vendor_profile_local_store.dart';
import '../application/shop_location_provider.dart';
import '../data/vendor_branding_local_store.dart';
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

  final uploader = ref.read(mediaUploadServiceProvider);
  String? coverImageUrl;
  String? imageUrl;
  String? upiQrUrl;

  final coverPath = draft.coverImagePath;
  if (coverPath != null &&
      coverPath.isNotEmpty &&
      await File(coverPath).exists()) {
    coverImageUrl = await uploader.uploadImageFile(
      filePath: coverPath,
      purpose: 'vendor_banner',
    );
  }

  final profilePath = draft.profileImagePath;
  if (profilePath != null &&
      profilePath.isNotEmpty &&
      await File(profilePath).exists()) {
    imageUrl = await uploader.uploadImageFile(
      filePath: profilePath,
      purpose: 'profile_image',
    );
  }

  final qrPath = draft.upiQrPath;
  if (qrPath != null && qrPath.isNotEmpty && await File(qrPath).exists()) {
    upiQrUrl = await uploader.uploadImageFile(
      filePath: qrPath,
      purpose: 'upi_qr',
    );
  }

  return (coverImageUrl: coverImageUrl, imageUrl: imageUrl, upiQrUrl: upiQrUrl);
}

/// Uploads any locally saved branding files and patches the vendor profile.
Future<void> syncPendingVendorBranding(WidgetRef ref) async {
  if (!AppConfig.useApi) return;

  final localStore = ref.read(vendorBrandingLocalStoreProvider);
  final paths = await localStore.read();
  if (paths.isEmpty) return;

  var profile = ref.read(myVendorProvider).asData?.value;
  profile ??= await ref.read(vendorRepositoryProvider).tryGetMyVendor();
  if (profile == null) return;

  final uploader = ref.read(mediaUploadServiceProvider);
  final body = <String, dynamic>{};

  if ((profile.coverImageUrl == null || profile.coverImageUrl!.isEmpty) &&
      paths.coverImagePath != null &&
      await File(paths.coverImagePath!).exists()) {
    body['coverImageUrl'] = await uploader.uploadImageFile(
      filePath: paths.coverImagePath!,
      purpose: 'vendor_banner',
    );
  }

  if ((profile.imageUrl == null || profile.imageUrl!.isEmpty) &&
      paths.profileImagePath != null &&
      await File(paths.profileImagePath!).exists()) {
    body['imageUrl'] = await uploader.uploadImageFile(
      filePath: paths.profileImagePath!,
      purpose: 'profile_image',
    );
  }

  if (body.isEmpty) return;

  await ref.read(vendorProfileProvider.notifier).updateProfile(body);
  ref.invalidate(myVendorProvider);
  ref.invalidate(vendorBrandingPathsProvider);
}

enum VendorBrandingSlot { cover, profile }

/// Persists a replacement banner/profile photo and patches the vendor profile.
Future<VendorBrandingPaths> saveVendorBrandingImage(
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

  if (!AppConfig.useApi) return persisted;

  final persistedPath = slot == VendorBrandingSlot.cover
      ? persisted.coverImagePath
      : persisted.profileImagePath;
  if (persistedPath == null || !await File(persistedPath).exists()) {
    return persisted;
  }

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
  ref.invalidate(myVendorProvider);
  return persisted;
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
    ref.invalidate(vendorBrandingPathsProvider);
    return created;
  } on Object catch (error) {
    final message = error.toString();
    if (message.contains('already exists') ||
        message.contains('Vendor profile already exists')) {
      await syncPendingVendorBranding(ref);
      rethrow;
    }
    rethrow;
  }
}
