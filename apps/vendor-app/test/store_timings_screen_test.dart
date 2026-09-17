import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/presentation/store_timings_screen.dart';
import 'package:vendor_app/features/store/application/operating_hours_provider.dart';
import 'package:vendor_app/features/store/domain/operating_hours.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<Widget> wrap(Widget child) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    return ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('store timings shows design defaults and weekly off sunday', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(
      await wrap(
        const StoreTimingsScreen(
          shopName: 'Sharma General Store',
          launchCtaLabel: 'Launch My Store',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('When are you open?'), findsOneWidget);
    expect(find.text('Step 6 of 6'), findsOneWidget);
    expect(find.text('Same hours every day'), findsOneWidget);
    expect(find.text('OPENS AT'), findsOneWidget);
    expect(find.text('CLOSES AT'), findsOneWidget);
    expect(find.text('09:00 AM'), findsOneWidget);
    expect(find.text('10:30 PM'), findsOneWidget);
    expect(find.text('WEEKLY OFF'), findsOneWidget);
    expect(find.text('Sunday marked closed'), findsOneWidget);
    expect(
      find.textContaining('Store → Operating Hours'),
      findsOneWidget,
    );
    expect(find.text('Launch My Store'), findsOneWidget);

    final sameHours = tester.widget<Switch>(
      find.byKey(const Key('store_timings_same_hours')),
    );
    expect(sameHours.value, isTrue);
  });

  testWidgets('toggling weekly off updates caption and persisted hours', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    late ProviderContainer container;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return const MaterialApp(
              home: StoreTimingsScreen(
                shopName: 'Sharma General Store',
                launchCtaLabel: 'Launch My Store',
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('store_timings_off_monday')));
    await tester.pumpAndSettle();

    expect(find.text('Monday & Sunday marked closed'), findsOneWidget);

    await tester.tap(find.byKey(const Key('store_timings_off_sunday')));
    await tester.pumpAndSettle();

    expect(find.text('Monday marked closed'), findsOneWidget);

    final config = container.read(operatingHoursProvider);
    expect(config.scheduleFor(Weekday.monday).isClosed, isTrue);
    expect(config.scheduleFor(Weekday.sunday).isClosed, isFalse);
    expect(config.scheduleFor(Weekday.tuesday).isClosed, isFalse);
    expect(config.scheduleFor(Weekday.tuesday).openMinutes, 9 * 60);
    expect(config.scheduleFor(Weekday.tuesday).closeMinutes, 22 * 60 + 30);
  });

  testWidgets('tapping a selected weekly off unselects it even when most days are closed', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: StoreTimingsScreen(
            shopName: 'Sharma General Store',
            launchCtaLabel: 'Launch My Store',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final day in [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
    ]) {
      await tester.tap(find.byKey(Key('store_timings_off_$day')));
      await tester.pumpAndSettle();
    }

    expect(
      find.text(
        'Monday, Tuesday, Wednesday, Thursday, Friday & Sunday marked closed',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('store_timings_off_sunday')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Monday, Tuesday, Wednesday, Thursday & Friday marked closed',
      ),
      findsOneWidget,
    );
  });

  testWidgets('cannot mark every weekday as weekly off', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    late ProviderContainer container;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: Builder(
          builder: (context) {
            container = ProviderScope.containerOf(context);
            return const MaterialApp(
              home: StoreTimingsScreen(
                shopName: 'Sharma General Store',
                launchCtaLabel: 'Launch My Store',
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final day in [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
    ]) {
      await tester.tap(find.byKey(Key('store_timings_off_$day')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('store_timings_off_saturday')));
    await tester.pump();

    expect(find.text('Keep at least one day open'), findsOneWidget);
    expect(
      find.text(
        'Monday, Tuesday, Wednesday, Thursday, Friday & Sunday marked closed',
      ),
      findsOneWidget,
    );

    final config = container.read(operatingHoursProvider);
    expect(config.scheduleFor(Weekday.saturday).isClosed, isFalse);
  });
}
