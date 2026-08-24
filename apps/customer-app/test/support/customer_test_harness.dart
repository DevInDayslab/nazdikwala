import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> mockCustomerPrefs([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

Future<ProviderContainer> createCustomerTestContainer({
  Map<String, Object> prefsValues = const {},
  List overrides = const [],
}) async {
  final prefs = await mockCustomerPrefs(prefsValues);
  return ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ...overrides,
    ],
  );
}

Future<void> pumpCustomerMaterialApp(
  WidgetTester tester, {
  required Widget home,
  Map<String, Object> prefsValues = const {},
  List overrides = const [],
}) async {
  final prefs = await mockCustomerPrefs(prefsValues);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        ...overrides,
      ],
      child: MaterialApp(home: home),
    ),
  );
}
