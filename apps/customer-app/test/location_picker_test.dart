import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/location/geo_distance.dart';
import 'package:customer_app/core/location/location_models.dart';
import 'package:customer_app/core/location/place_geocoding_service.dart';
import 'package:customer_app/core/location/place_suggestion.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/home/data/location_picker_filters.dart';
import 'package:customer_app/features/home/presentation/location_picker_sheet.dart';
import 'package:customer_app/features/home/presentation/widgets/home_header.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePlaceGeocodingService implements PlaceGeocodingService {
  @override
  Future<List<PlaceSuggestion>> search(String query) async {
    if (query.toLowerCase().contains('connaught')) {
      return const [
        PlaceSuggestion(
          name: 'Connaught Place',
          city: 'New Delhi',
          pincode: '110001',
          latitude: 28.6315,
          longitude: 77.2167,
        ),
      ];
    }
    return const [];
  }

  @override
  Future<PlaceSuggestion> reverse({
    required double latitude,
    required double longitude,
  }) async {
    return PlaceSuggestion(
      name: 'Bandra West',
      city: 'Mumbai',
      pincode: '400050',
      latitude: latitude,
      longitude: longitude,
    );
  }
}

void main() {
  const homeAddress = SavedAddress(
    id: 'addr-home',
    label: 'Home',
    houseNumber: '42',
    street: 'MP Nagar Zone 2',
    city: 'Bhopal',
    pincode: '462011',
    isDefault: true,
  );
  const workAddress = SavedAddress(
    id: 'addr-work',
    label: 'Work',
    houseNumber: 'Office 3B',
    street: 'Arera Colony',
    city: 'Bhopal',
    pincode: '462016',
    latitude: 23.2156,
    longitude: 77.4305,
  );

  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<SharedPreferences> prefs() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  Future<ProviderContainer> pumpLocationHome(
    WidgetTester tester,
    SharedPreferences sharedPrefs,
  ) async {
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          placeGeocodingServiceProvider.overrideWithValue(
            _FakePlaceGeocodingService(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return Scaffold(
                body: HomeTopBar(
                  onLocationTap: () => showLocationPickerSheet(context),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();
    return container;
  }

  test('location picker filters saved addresses', () {
    final matches = filterSavedAddresses([homeAddress, workAddress], 'arera');
    expect(matches, hasLength(1));
    expect(matches.single.label, 'Work');
  });

  testWidgets('home location icon opens the location picker sheet', (
    tester,
  ) async {
    await setPhoneSize(tester);
    await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Start typing your location'), findsOneWidget);
    expect(find.text('Auto-detect current location'), findsOneWidget);
    expect(find.text('SAVED ADDRESSES'), findsOneWidget);
    expect(find.text('FIND A PLACE'), findsOneWidget);
    expect(
      find.text('Type an area, landmark, or city to search'),
      findsOneWidget,
    );
    expect(find.text('Work'), findsOneWidget);
    expect(find.text('Set your location'), findsOneWidget);
    expect(find.text('Enable GPS or search an area'), findsOneWidget);
    expect(find.text('MP Nagar, Bhopal'), findsNothing);
    expect(find.text('POPULAR LOCALITIES'), findsNothing);
    final workDistance = distanceLabelBetween(
      originLatitude: GeoCoordinates.bhopal.latitude,
      originLongitude: GeoCoordinates.bhopal.longitude,
      destinationLatitude: workAddress.latitude,
      destinationLongitude: workAddress.longitude,
    );
    expect(find.text(workDistance), findsOneWidget);
  });

  testWidgets('searching shows geocoded places outside Bhopal', (tester) async {
    await setPhoneSize(tester);
    await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.enterText(
      find.byKey(const Key('location-picker-search')),
      'Connaught Place',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Connaught Place, New Delhi'), findsOneWidget);
    expect(find.text('MP Nagar, Bhopal'), findsNothing);
  });

  testWidgets('selecting a geocoded place stores coordinates', (tester) async {
    await setPhoneSize(tester);
    final container = await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.enterText(
      find.byKey(const Key('location-picker-search')),
      'Connaught Place',
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('Connaught Place, New Delhi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final location = container.read(onboardingProvider);
    expect(location.addressLabel, 'Connaught Place');
    expect(location.street, 'Connaught Place');
    expect(location.city, 'New Delhi');
    expect(location.pincode, '110001');
    expect(location.latitude, 28.6315);
    expect(location.longitude, 77.2167);
  });

  testWidgets('selecting a saved address updates the current location', (
    tester,
  ) async {
    await setPhoneSize(tester);
    final container = await pumpLocationHome(tester, await prefs());

    await tester.tap(find.byKey(const Key('home-location-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    await tester.tap(find.text('Work'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    final location = container.read(onboardingProvider);
    expect(location.addressLabel, 'Work');
    expect(location.street, 'Arera Colony');
    expect(location.city, 'Bhopal');
    expect(location.latitude, 23.2156);
    expect(location.longitude, 77.4305);
  });

  testWidgets('picker can be closed without choosing a location', (
    tester,
  ) async {
    await setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final sharedPrefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPrefs),
          placeGeocodingServiceProvider.overrideWithValue(
            _FakePlaceGeocodingService(),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: TextButton(
                  onPressed: () => showLocationPickerSheet(context),
                  child: const Text('open-location-picker'),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('open-location-picker'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.byKey(const Key('location-picker-close')), findsOneWidget);
    expect(find.text('Set your location'), findsOneWidget);

    await tester.tap(find.byKey(const Key('location-picker-close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Set your location'), findsNothing);
    expect(find.text('open-location-picker'), findsOneWidget);
  });

  testWidgets(
    'failed geocoding search shows an error instead of Bhopal mocks',
    (tester) async {
      await setPhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final sharedPrefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPrefs),
            placeGeocodingServiceProvider.overrideWithValue(
              _ThrowingPlaceGeocodingService(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const Scaffold(body: LocationPickerSheet()),
          ),
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.byKey(const Key('location-picker-search')),
        'Mumbai',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Could not search places. Try again.'), findsOneWidget);
      expect(find.text('MP Nagar, Bhopal'), findsNothing);
    },
  );
}

class _ThrowingPlaceGeocodingService implements PlaceGeocodingService {
  @override
  Future<List<PlaceSuggestion>> search(String query) {
    throw const PlaceSearchException();
  }

  @override
  Future<PlaceSuggestion> reverse({
    required double latitude,
    required double longitude,
  }) {
    throw UnimplementedError();
  }
}
