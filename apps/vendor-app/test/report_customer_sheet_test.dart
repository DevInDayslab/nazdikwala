import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/trust/presentation/report_customer_sheet.dart';

void main() {
  testWidgets('report sheet tolerates reason and field interaction', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Consumer(
            builder: (context, ref, _) {
              return Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () {
                      showReportCustomerSheet(
                        context: context,
                        ref: ref,
                        customerName: 'Test Customer',
                        reportedUserId: 'user-1',
                      );
                    },
                    child: const Text('Report'),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Other'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'details');
    await tester.pump();

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
