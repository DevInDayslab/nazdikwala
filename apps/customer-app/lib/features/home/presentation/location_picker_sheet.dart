import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/location/geo_distance.dart';
import '../../../core/location/location_models.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/location/save_chosen_place.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_responsive.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../profile/application/profile_provider.dart';
import '../../profile/data/profile_models.dart';
import '../data/location_picker_filters.dart';
import '../../../core/location/place_geocoding_service.dart';
import '../../../core/location/place_suggestion.dart';
import 'widgets/location_picker_widgets.dart';

Future<void> showLocationPickerSheet(
  BuildContext context, {
  bool requireChoice = false,
}) {
  final r = context.r;

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: !requireChoice,
    enableDrag: !requireChoice,
    backgroundColor: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(r.radiusXl)),
    ),
    builder: (context) => LocationPickerSheet(requireChoice: requireChoice),
  );
}

class LocationPickerSheet extends ConsumerStatefulWidget {
  const LocationPickerSheet({super.key, this.requireChoice = false});

  final bool requireChoice;

  @override
  ConsumerState<LocationPickerSheet> createState() =>
      _LocationPickerSheetState();
}

class _LocationPickerSheetState extends ConsumerState<LocationPickerSheet> {
  static const _searchDebounce = Duration(milliseconds: 350);

  late final TextEditingController _searchController;
  var _query = '';
  var _detecting = false;
  var _searching = false;
  var _suggestions = const <PlaceSuggestion>[];
  String? _searchError;
  Timer? _debounce;
  int _searchToken = 0;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  bool get _canDismiss {
    if (!widget.requireChoice) {
      return true;
    }
    return ref.read(onboardingProvider).hasUserChosenLocation;
  }

  void _onQueryChanged(String value) {
    _debounce?.cancel();
    setState(() {
      _query = value;
      _searchError = null;
      if (value.trim().length < 2) {
        _searching = false;
        _suggestions = const [];
      }
    });

    final trimmed = value.trim();
    if (trimmed.length < 2) {
      return;
    }

    _debounce = Timer(_searchDebounce, () => _searchPlaces(trimmed));
  }

  Future<void> _searchPlaces(String query) async {
    final token = ++_searchToken;
    setState(() {
      _searching = true;
      _searchError = null;
    });

    try {
      final results = await ref.read(placeGeocodingServiceProvider).search(query);
      if (!mounted || token != _searchToken) {
        return;
      }
      setState(() {
        _suggestions = results;
        _searching = false;
        if (results.isEmpty) {
          _searchError = 'No places match your search';
        }
      });
    } on PlaceSearchException catch (error) {
      if (!mounted || token != _searchToken) {
        return;
      }
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchError = error.message;
      });
    } on Exception {
      if (!mounted || token != _searchToken) {
        return;
      }
      setState(() {
        _suggestions = const [];
        _searching = false;
        _searchError = 'Could not search places. Try again.';
      });
    }
  }

  void _closeIfAllowed() {
    if (_canDismiss) {
      Navigator.of(context).pop();
    }
  }

  void _applyAddress(SavedAddress address) {
    if (address.latitude == null || address.longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This address has no map location. Search a place instead.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    ref.read(onboardingProvider.notifier).setAddress(
          houseNumber: address.houseNumber,
          street: address.street,
          city: address.city,
          pincode: address.pincode,
          addressLabel: address.label,
          latitude: address.latitude,
          longitude: address.longitude,
        );
    ref.read(profileProvider.notifier).setDefaultAddress(address.id);
    invalidateLocationConsumers(ref);
    Navigator.of(context).pop();
  }

  void _applySuggestion(PlaceSuggestion suggestion) {
    saveChosenPlace(ref, suggestion);
    Navigator.of(context).pop();
  }

  Future<void> _autoDetect() async {
    setState(() => _detecting = true);

    try {
      final suggestion = await captureDevicePlace(ref);
      if (!mounted) {
        return;
      }
      _applySuggestion(suggestion);
    } on DeviceLocationException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on Exception {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not detect your current location'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _detecting = false);
      }
    }
  }

  String _distanceForAddress(SavedAddress address, GeoCoordinates origin) {
    return distanceLabelBetween(
      originLatitude: origin.latitude,
      originLongitude: origin.longitude,
      destinationLatitude: address.latitude,
      destinationLongitude: address.longitude,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = context.r;
    final location = ref.watch(onboardingProvider);
    final origin = ref.watch(currentCoordinatesProvider);
    final addresses = filterSavedAddresses(
      ref.watch(profileProvider).addresses,
      _query,
    );
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;
    final showSearchResults = _query.trim().length >= 2;
    final canClose = !widget.requireChoice || location.hasUserChosenLocation;

    return PopScope(
      canPop: canClose,
      child: SizedBox(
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
              onClose: canClose ? _closeIfAllowed : null,
            ),
            LocationPickerSearchField(
              controller: _searchController,
              onChanged: _onQueryChanged,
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
                        distanceLabel: _distanceForAddress(address, origin),
                        onTap: () => _applyAddress(address),
                      ),
                    ),
                  LocationPickerSectionLabel(
                    label: showSearchResults ? 'SEARCH RESULTS' : 'FIND A PLACE',
                  ),
                  if (!showSearchResults)
                    const LocationPickerEmptyHint(
                      message: 'Type an area, landmark, or city to search',
                    )
                  else if (_searching)
                    const LocationPickerEmptyHint(message: 'Searching places...')
                  else if (_suggestions.isEmpty)
                    LocationPickerEmptyHint(
                      message: _searchError ?? 'No places match your search',
                    )
                  else
                    ..._suggestions.map(
                      (suggestion) => LocationPickerLocalityTile(
                        suggestion: suggestion,
                        onTap: () => _applySuggestion(suggestion),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
