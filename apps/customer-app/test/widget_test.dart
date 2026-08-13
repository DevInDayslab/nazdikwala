import 'package:customer_app/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders customer app placeholder', (WidgetTester tester) async {
    await tester.pumpWidget(const CustomerApp());

    expect(find.text('Nazdikwala — Customer App'), findsOneWidget);
  });
}
