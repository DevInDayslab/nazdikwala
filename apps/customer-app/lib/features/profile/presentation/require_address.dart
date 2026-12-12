import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/place_suggestion.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../../core/theme/app_text.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../application/profile_provider.dart';
import '../data/profile_models.dart';
import 'profile_screens.dart';

/// A signed-in shopper always has one saved address. With none, the current
/// location is saved as Home; location is required until that works.
Future<void> requireSavedAddress(BuildContext context, WidgetRef ref) async {
  if (!AppConfig.useApi) return;
  if (!ref.read(onboardingProvider).isAuthenticated) return;

  final repository = ref.read(profileRepositoryProvider);
  try {
    if ((await repository.listAddresses()).isNotEmpty) return;
  } on Object {
    // Offline or signed out: never add a second copy on a guess.
    return;
  }

  while (context.mounted) {
    String problem;
    try {
      final place = await captureDevicePlace(ref);
      if (!context.mounted) return;
      if (place.city.isEmpty || place.pincode.isEmpty) {
        // Found the spot but not the postal address: ask for the rest.
        await showAddAddressSheet(context, prefill: place);
        if ((await repository.listAddresses()).isNotEmpty) return;
        problem = 'Save your address to continue.';
      } else {
        await _save(ref, place);
        return;
      }
    } on DeviceLocationException catch (error) {
      problem = error.message;
    } on Object {
      problem = 'Could not save your address. Check your connection.';
    }
    if (!context.mounted) return;
    final manual = await _showLocationSheet(context, problem);
    if (!manual || !context.mounted) continue;
    await showAddAddressSheet(context);
    try {
      if ((await repository.listAddresses()).isNotEmpty) return;
    } on Object {
      // Offline: ask again.
    }
  }
}

/// Cannot be dismissed: an address is required. True to type one in instead.
Future<bool> _showLocationSheet(BuildContext context, String problem) async {
  final manual = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.r.radiusXl),
      ),
    ),
    builder: (context) {
      final r = context.r;
      final size = Size.fromHeight(r.rw(50));
      final shape = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(r.radiusLg),
      );
      return PopScope(
        canPop: false,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              r.rw(20),
              r.rw(24),
              r.rw(20),
              r.rw(12),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: r.rw(72),
                    height: r.rw(72),
                    decoration: const BoxDecoration(
                      color: AppColors.navySoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.mapPin,
                      size: r.rw(32),
                      color: AppColors.brandOrange,
                    ),
                  ),
                ),
                VGapPx(16),
                Text(
                  'Set your location',
                  textAlign: TextAlign.center,
                  style: AppText.headline(context),
                ),
                VGapPx(6),
                Text(
                  problem,
                  textAlign: TextAlign.center,
                  style: AppText.body(context, color: AppColors.textSecondary),
                ),
                VGapPx(24),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: Icon(LucideIcons.locateFixed, size: r.rw(18)),
                  label: const Text('Use current location'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    minimumSize: size,
                    shape: shape,
                    textStyle: AppText.title(context),
                  ),
                ),
                VGapPx(10),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.navy,
                    side: const BorderSide(color: AppColors.border),
                    minimumSize: size,
                    shape: shape,
                    textStyle: AppText.title(context),
                  ),
                  child: const Text('Enter address manually'),
                ),
                VGapPx(4),
                const TextButton(
                  onPressed: openAppSettings,
                  child: Text('Open settings'),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return manual ?? false;
}

Future<void> _save(WidgetRef ref, PlaceSuggestion place) async {
  await ref
      .read(profileProvider.notifier)
      .addAddress(
        SavedAddress(
          id: '',
          label: 'Home',
          houseNumber: '',
          street: place.name,
          city: place.city,
          pincode: place.pincode,
          isDefault: true,
          latitude: place.latitude,
          longitude: place.longitude,
        ),
      );
  saveChosenPlace(ref, place);
}
