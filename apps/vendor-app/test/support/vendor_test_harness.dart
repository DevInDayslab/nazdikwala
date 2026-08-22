import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/features/onboarding/data/shop_location_local_store.dart';
import 'package:vendor_app/features/store/data/operating_hours_local_store.dart';

/// Wraps [child] with Riverpod + mocked prefs suitable for shell tests.
///
/// Auto-availability is disabled so Online/Offline follows [manualOnline]
/// and does not depend on the wall clock.
Future<void> pumpVendorShell(
  WidgetTester tester, {
  required Widget home,
}) async {
  SharedPreferences.setMockInitialValues({
    operatingHoursStorageKey: jsonEncode({
      'autoAvailabilityEnabled': false,
      'manualOnline': true,
      'days': <Object>[],
    }),
  });
  final prefs = await SharedPreferences.getInstance();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: MaterialApp(home: home),
    ),
  );
}
