import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/config/app_config.dart';
import '../../../core/location/place_suggestion.dart';
import '../../../core/location/save_chosen_place.dart';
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
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Text('Your location is needed'),
          content: Text(problem),
          actions: [
            const TextButton(
              onPressed: openAppSettings,
              child: Text('Open settings'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }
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
