import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/home/presentation/widgets/vendor_bottom_nav.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/features/store/application/operating_hours_provider.dart';
import 'package:vendor_app/features/store/data/operating_hours_local_store.dart';
import 'package:vendor_app/features/store/domain/operating_hours.dart';
import 'package:vendor_app/features/store/presentation/operating_hours_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void setPhoneSize(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<ProviderContainer> createContainer({
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(
      Map<String, Object>.from(initialPrefs),
    );
    final prefs = await SharedPreferences.getInstance();
    return ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
  }

  Future<void> pumpScreen(
    WidgetTester tester, {
    Map<String, Object>? initialPrefs,
  }) async {
    SharedPreferences.setMockInitialValues(
      Map<String, Object>.from(initialPrefs ?? const {}),
    );
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(home: OperatingHoursScreen()),
      ),
    );
  }

  group('OperatingHoursConfig', () {
    test('defaults match design: Mon–Sat open, Sunday closed, auto on', () {
      final config = OperatingHoursConfig.defaults();
      expect(config.autoAvailabilityEnabled, isTrue);
      expect(config.days, hasLength(7));
      expect(config.scheduleFor(Weekday.monday).isClosed, isFalse);
      expect(config.scheduleFor(Weekday.monday).rangeLabel, '09:00 AM – 10:30 PM');
      expect(config.scheduleFor(Weekday.sunday).isClosed, isTrue);
      expect(config.scheduleFor(Weekday.sunday).rangeLabel, 'CLOSED');
    });

    test('isOpenAt respects closed days and time windows', () {
      final config = OperatingHoursConfig.defaults();
      final mondayMorning = DateTime(2026, 8, 17, 10, 0); // Monday
      final mondayNight = DateTime(2026, 8, 17, 23, 0);
      final sundayNoon = DateTime(2026, 8, 16, 12, 0); // Sunday

      expect(config.isOpenAt(mondayMorning), isTrue);
      expect(config.isOpenAt(mondayNight), isFalse);
      expect(config.isOpenAt(sundayNoon), isFalse);
    });

    test('auto availability drives effective online status', () {
      final open = OperatingHoursConfig.defaults();
      final mondayMorning = DateTime(2026, 8, 17, 10, 0);
      expect(open.isEffectivelyOnline(mondayMorning), isTrue);

      final manualOffline = open.copyWith(
        autoAvailabilityEnabled: false,
        manualOnline: false,
      );
      expect(manualOffline.isEffectivelyOnline(mondayMorning), isFalse);
    });

    test('lunch break forces offline during the window when enabled', () {
      final config = OperatingHoursConfig.defaults().copyWith(
        lunchBreak: const LunchBreak(
          enabled: true,
          fromMinutes: 14 * 60,
          untilMinutes: 16 * 60,
        ),
      );
      final beforeBreak = DateTime(2026, 8, 17, 13, 59);
      final duringBreak = DateTime(2026, 8, 17, 15, 0);
      final afterBreak = DateTime(2026, 8, 17, 16, 0);

      expect(config.isOpenAt(beforeBreak), isTrue);
      expect(config.isOpenAt(duringBreak), isFalse);
      expect(config.isOpenAt(afterBreak), isTrue);
      expect(config.isEffectivelyOnline(duringBreak), isFalse);
    });

    test('fromJson restores lunch break and ignores missing lunch field', () {
      final withLunch = OperatingHoursConfig.defaults().copyWith(
        lunchBreak: const LunchBreak(
          enabled: true,
          fromMinutes: 13 * 60,
          untilMinutes: 15 * 60,
        ),
      );
      final restored = OperatingHoursConfig.fromJson(withLunch.toJson());
      expect(restored.lunchBreak.enabled, isTrue);
      expect(restored.lunchBreak.fromMinutes, 13 * 60);
      expect(restored.lunchBreak.untilMinutes, 15 * 60);

      final legacy = OperatingHoursConfig.fromJson({
        'autoAvailabilityEnabled': true,
        'manualOnline': true,
        'days': [],
      });
      expect(legacy.lunchBreak.enabled, isFalse);
      expect(legacy.lunchBreak.fromMinutes, 14 * 60);
      expect(legacy.lunchBreak.untilMinutes, 16 * 60);
    });
  });

  group('OperatingHoursNotifier', () {
    test('persists auto toggle and day edits', () async {
      final container = await createContainer();
      addTearDown(container.dispose);

      await container
          .read(operatingHoursProvider.notifier)
          .setAutoAvailabilityEnabled(false);

      await container.read(operatingHoursProvider.notifier).updateDay(
            const DaySchedule(
              day: Weekday.sunday,
              isClosed: false,
              openMinutes: 10 * 60,
              closeMinutes: 14 * 60,
            ),
          );

      final state = container.read(operatingHoursProvider);
      expect(state.autoAvailabilityEnabled, isFalse);
      expect(state.scheduleFor(Weekday.sunday).isClosed, isFalse);
      expect(state.scheduleFor(Weekday.sunday).rangeLabel, '10:00 AM – 02:00 PM');

      final prefs = container.read(sharedPreferencesProvider);
      final raw = prefs.getString(operatingHoursStorageKey);
      expect(raw, isNotNull);
      final reloaded = OperatingHoursConfig.fromJson(
        jsonDecode(raw!) as Map<String, dynamic>,
      );
      expect(reloaded.autoAvailabilityEnabled, isFalse);
      expect(reloaded.scheduleFor(Weekday.sunday).openMinutes, 10 * 60);
    });

    test('persists lunch break toggle and times', () async {
      final container = await createContainer();
      addTearDown(container.dispose);

      await container
          .read(operatingHoursProvider.notifier)
          .setLunchBreakEnabled(true);
      await container.read(operatingHoursProvider.notifier).setLunchBreakTimes(
            fromMinutes: 13 * 60 + 30,
            untilMinutes: 15 * 60,
          );

      final state = container.read(operatingHoursProvider);
      expect(state.lunchBreak.enabled, isTrue);
      expect(state.lunchBreak.fromMinutes, 13 * 60 + 30);
      expect(state.lunchBreak.untilMinutes, 15 * 60);

      final prefs = container.read(sharedPreferencesProvider);
      final raw = prefs.getString(operatingHoursStorageKey);
      final reloaded = OperatingHoursConfig.fromJson(
        jsonDecode(raw!) as Map<String, dynamic>,
      );
      expect(reloaded.lunchBreak.enabled, isTrue);
      expect(reloaded.lunchBreak.fromMinutes, 13 * 60 + 30);
      expect(reloaded.lunchBreak.untilMinutes, 15 * 60);
    });
  });

  group('OperatingHoursScreen', () {
    testWidgets('renders auto card, week days, and closed badge', (tester) async {
      setPhoneSize(tester);
      await pumpScreen(tester);

      expect(find.text('Operating Hours'), findsOneWidget);
      expect(find.textContaining('automatically toggles Online / Offline'), findsOneWidget);
      expect(find.text('Monday'), findsOneWidget);
      expect(find.text('Sunday'), findsOneWidget);
      expect(find.text('CLOSED'), findsOneWidget);
      expect(find.text('09:00 AM – 10:30 PM'), findsNWidgets(6));
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Lunch break'), findsOneWidget);
      expect(find.text('Store goes Offline during this window'), findsOneWidget);
      expect(find.byKey(const Key('operating_hours_lunch_toggle')), findsOneWidget);
    });

    testWidgets('lunch toggle reveals break times and updates provider', (
      tester,
    ) async {
      setPhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(home: OperatingHoursScreen());
            },
          ),
        ),
      );

      expect(find.text('BREAK FROM'), findsNothing);
      expect(container.read(operatingHoursProvider).lunchBreak.enabled, isFalse);

      await tester.ensureVisible(
        find.byKey(const Key('operating_hours_lunch_toggle')),
      );
      await tester.tap(find.byKey(const Key('operating_hours_lunch_toggle')));
      await tester.pumpAndSettle();

      expect(container.read(operatingHoursProvider).lunchBreak.enabled, isTrue);
      expect(find.text('BREAK FROM'), findsOneWidget);
      expect(find.text('BREAK UNTIL'), findsOneWidget);
      expect(find.text('02:00 PM'), findsOneWidget);
      expect(find.text('04:00 PM'), findsOneWidget);
    });

    testWidgets('lunch time opens select-time dialog and saves with AM/PM', (
      tester,
    ) async {
      setPhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(home: OperatingHoursScreen());
            },
          ),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('operating_hours_lunch_toggle')),
      );
      await tester.tap(find.byKey(const Key('operating_hours_lunch_toggle')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('operating_hours_lunch_from')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('operating_hours_lunch_from')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('select_time_hour')), findsOneWidget);
      expect(find.byKey(const Key('select_time_minute')), findsOneWidget);
      expect(find.byKey(const Key('select_time_am')), findsOneWidget);
      expect(find.byKey(const Key('select_time_pm')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('select_time_hour')), '01');
      await tester.enterText(find.byKey(const Key('select_time_minute')), '30');
      await tester.tap(find.byKey(const Key('select_time_pm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('select_time_ok')));
      await tester.pumpAndSettle();

      expect(
        container.read(operatingHoursProvider).lunchBreak.fromMinutes,
        13 * 60 + 30,
      );
      expect(find.text('01:30 PM'), findsOneWidget);
    });

    testWidgets('edit mode opens day sheet and saves closed day open', (
      tester,
    ) async {
      setPhoneSize(tester);
      await pumpScreen(tester);

      await tester.tap(find.byKey(const Key('operating_hours_edit_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('operating_hours_day_sunday')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('operating_hours_day_sunday')));
      await tester.pumpAndSettle();

      expect(find.text('Closed all day'), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit_day_closed_toggle')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('edit_day_open_time')), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit_day_save')));
      await tester.pumpAndSettle();

      expect(find.text('CLOSED'), findsNothing);
      expect(find.text('09:00 AM – 10:30 PM'), findsNWidgets(7));
    });

    testWidgets('auto toggle updates provider state', (tester) async {
      setPhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: Builder(
            builder: (context) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(home: OperatingHoursScreen());
            },
          ),
        ),
      );

      expect(container.read(operatingHoursProvider).autoAvailabilityEnabled, isTrue);

      await tester.tap(find.byKey(const Key('operating_hours_auto_toggle')));
      await tester.pumpAndSettle();

      expect(
        container.read(operatingHoursProvider).autoAvailabilityEnabled,
        isFalse,
      );
    });

    testWidgets('store menu opens operating hours screen', (tester) async {
      setPhoneSize(tester);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
          ],
          child: MaterialApp(
            home: VendorShellScreen(initialTab: VendorNavItem.store),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('store_menu_operating_hours')));
      await tester.pumpAndSettle();

      expect(find.byType(OperatingHoursScreen), findsOneWidget);
      expect(find.text('Operating Hours'), findsOneWidget);
      expect(find.byType(VendorBottomNav), findsNothing);
    });
  });
}
