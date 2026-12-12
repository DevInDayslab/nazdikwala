import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/presentation/welcome_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('terms are a footer notice, not a checkbox', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: WelcomeScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(Checkbox), findsNothing);
    final notice = find.textContaining(
      'By continuing, you agree to our',
      findRichText: true,
    );
    expect(notice, findsOneWidget);
    // Pinned to the bottom of the screen.
    expect(tester.getBottomLeft(notice).dy, greaterThan(790));
  });
}
