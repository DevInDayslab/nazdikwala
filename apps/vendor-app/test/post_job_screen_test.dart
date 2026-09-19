import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/jobs/presentation/post_job_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('employment type is a dropdown of standard job types', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: PostJobScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('employment_type')), findsOneWidget);
    expect(find.text('Full-time'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Full-time / Part-time'), findsNothing);

    await tester.tap(find.byKey(const Key('employment_type')));
    await tester.pumpAndSettle();

    for (final type in [
      'Part-time',
      'Contract',
      'Freelance',
      'Internship',
      'Temporary',
    ]) {
      expect(find.text(type), findsOneWidget);
    }
  });
}
