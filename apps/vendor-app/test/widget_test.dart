import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/main.dart';

void main() {
  testWidgets('renders vendor app placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(const VendorApp());

    expect(find.text('Nazdikwala — Vendor App'), findsOneWidget);
  });
}
