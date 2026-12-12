import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/application/onboarding_provider.dart';
import 'package:customer_app/features/onboarding/presentation/otp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('soft keyboard backspace walks back through the code', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    container.read(onboardingProvider.notifier).setPhoneNumber('9876543210');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          // The test font is far wider than Figtree; shrink it to fit.
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(0.8)),
            child: child!,
          ),
          home: const OtpScreen(),
        ),
      ),
    );
    await tester.pump();

    String box(int i) => tester
        .widget<Text>(
          find.descendant(
            of: find.byKey(Key('otp-box-$i')),
            matching: find.byType(Text),
          ),
        )
        .data!;

    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1230');
    await tester.pump();
    expect([for (var i = 0; i < 6; i++) box(i)].join(), '1230');

    // Each backspace removes the last digit, with no empty box in the way.
    for (final left in ['123', '12', '1', '']) {
      await tester.enterText(find.byType(TextField), left);
      await tester.pump();
      expect([for (var i = 0; i < 6; i++) box(i)].join(), left);
    }

    await tester.pumpWidget(const SizedBox());
  });
}
