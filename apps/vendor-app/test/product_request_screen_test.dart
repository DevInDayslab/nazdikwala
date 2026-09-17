import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/onboarding/presentation/product_request_screen.dart';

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
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(home: child),
    );
  }

  testWidgets('request form requires name, mrp and description', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const ProductRequestScreen()));
    await tester.pump();

    expect(find.text('Request a product'), findsOneWidget);
    expect(find.text('Add product photo'), findsOneWidget);
    expect(find.text('Optional'), findsOneWidget);
    expect(find.text('PRODUCT NAME'), findsOneWidget);
    expect(find.text('MRP'), findsOneWidget);
    expect(find.text('DESCRIPTION'), findsOneWidget);
    expect(
      find.text('Your request will be reviewed by the admin'),
      findsOneWidget,
    );

    var submit = tester.widget<ElevatedButton>(
      find.byKey(const Key('product_request_submit')),
    );
    expect(submit.onPressed, isNull);

    await tester.enterText(find.byType(TextField).at(0), 'Amul Butter 100g');
    await tester.enterText(find.byType(TextField).at(1), '48');
    await tester.pump();

    submit = tester.widget<ElevatedButton>(
      find.byKey(const Key('product_request_submit')),
    );
    expect(submit.onPressed, isNull);

    await tester.enterText(
      find.byType(TextField).at(2),
      'Salted butter, 100 gram pack',
    );
    await tester.pump();

    submit = tester.widget<ElevatedButton>(
      find.byKey(const Key('product_request_submit')),
    );
    expect(submit.onPressed, isNotNull);
  });

  testWidgets('send request succeeds without a photo in preview mode', (
    WidgetTester tester,
  ) async {
    setPhoneSize(tester);

    await tester.pumpWidget(await wrap(const ProductRequestScreen()));
    await tester.pump();

    await tester.enterText(find.byType(TextField).at(0), 'Amul Butter 100g');
    await tester.enterText(find.byType(TextField).at(1), '48');
    await tester.enterText(
      find.byType(TextField).at(2),
      'Salted butter, 100 gram pack',
    );
    await tester.pump();

    final submitButton = find.byKey(const Key('product_request_submit'));
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text("Request sent. We'll add it to the list."),
      findsOneWidget,
    );
  });
}
