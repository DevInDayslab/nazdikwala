import 'package:customer_app/features/events/data/events_repository.dart';
import 'package:customer_app/features/events/presentation/ticket_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('ticket detail renders a QR image from qrPayload', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const ticket = EventTicket(
      id: 't1',
      eventId: 'e1',
      ticketCode: 'NWABCDEFGHIJ',
      status: 'CONFIRMED',
      quantity: 1,
      amountMinor: 10000,
      qrPayload: 'nw1.t1.NWABCDEFGHIJ.abc123',
      eventTitle: 'Night Market',
    );

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: TicketDetailScreen(ticketId: 't1', initial: ticket),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('ticket_qr_image')), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('Night Market'), findsOneWidget);
  });
}
