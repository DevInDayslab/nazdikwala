import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../data/location_picker_mock_data.dart';
import '../data/location_picker_models.dart';
import 'widgets/location_picker_widgets.dart';

Future<void> showLocationPickerSheet(BuildContext context) {
  final r = context.r;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (context) => const LocationPickerSheet(),
  );
}

class LocationPickerSheet extends ConsumerStatefulWidget {
  const LocationPickerSheet({super.key});

  @override
  ConsumerState<LocationPickerSheet> createState() =>
      _LocationPickerSheetState();
}

class _LocationPickerSheetState extends ConsumerState<LocationPickerSheet> {
  late final TextEditingController _searchController;
  var _query = '';
  var _detecting = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _applyAddress(SavedAddress address) {
    ref
        .read(onboardingProvider.notifier)
        .setAddress(
          houseNumber: address.houseNumber,
          street: address.street,
          city: address.city,
          pincode: address.pincode,
          addressLabel: address.label,
        );
    ref.read(profileProvider.notifier).setDefaultAddress(address.id);
    Navigator.of(context).pop();
  }

  void _applyLocality(PopularLocality locality) {
    ref
        .read(onboardingProvider.notifier)
        .setAddress(
          houseNumber: '',
          street: locality.name,
          city: locality.city,
          pincode: locality.pincode,
          addressLabel: locality.name,
        );
    Navigator.of(context).pop();
  }

  Future<void> _autoDetect() async {
    setState(() => _detecting = true);
    final status = await Permission.locationWhenInUse.request();
    if (!mounted) {
      return;
    }

    setState(() => _detecting = false);

    if (!status.isGranted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Allow location access to detect your area'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final detected = LocationPickerMockData.detectedLocation;
    ref
        .read(onboardingProvider.notifier)
        .setAddress(
          houseNumber: '',
          street: detected.street,
          city: detected.city,
          pincode: detected.pincode,
          addressLabel: detected.label,
        );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final location = ref.watch(onboardingProvider);
    final addresses = LocationPickerMockData.filterAddresses(
      ref.watch(profileProvider).addresses,
      _query,
    );
    final localities = LocationPickerMockData.filterLocalities(_query);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return SizedBox(
      height: maxHeight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VGapPx(10),
          Center(
            child: Container(
              width: r.rw(36),
              height: r.rh(4),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(r.rw(99)),
              ),
            ),
          ),
          VGapPx(10),
          LocationPickerHeader(
            title: locationPickerTitle(location),
            subtitle: locationPickerSubtitle(location),
            onClose: () => Navigator.of(context).pop(),
          ),
          LocationPickerSearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
          ),
          LocationPickerDetectButton(onTap: _autoDetect, isLoading: _detecting),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(bottom: r.rh(24)),
              children: [
                const LocationPickerSectionLabel(label: 'SAVED ADDRESSES'),
                if (addresses.isEmpty)
                  const LocationPickerEmptyHint(
                    message: 'No saved addresses match your search',
                  )
                else
                  ...addresses.map(
                    (address) => LocationPickerAddressTile(
                      address: address,
                      distanceLabel: LocationPickerMockData.distanceForAddress(
                        address.id,
                      ),
                      onTap: () => _applyAddress(address),
                    ),
                  ),
                const LocationPickerSectionLabel(label: 'POPULAR LOCALITIES'),
                if (localities.isEmpty)
                  const LocationPickerEmptyHint(
                    message: 'No localities match your search',
                  )
                else
                  ...localities.map(
                    (locality) => LocationPickerLocalityTile(
                      locality: locality,
                      onTap: () => _applyLocality(locality),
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
