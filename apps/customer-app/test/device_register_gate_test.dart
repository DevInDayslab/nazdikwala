import 'package:customer_app/features/auth/data/device_registration.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DeviceRegisterGate gate;

  setUp(() {
    gate = DeviceRegisterGate();
  });

  test('skips a second register of the same token', () async {
    var sends = 0;
    Future<void> send() async {
      sends += 1;
    }

    await gate.run('token-aaaaaaaaaa', send);
    await gate.run('token-aaaaaaaaaa', send);
    expect(sends, 1);
    expect(gate.lastToken, 'token-aaaaaaaaaa');
  });

  test('coalesces concurrent registers of the same token', () async {
    var sends = 0;
    Future<void> send() async {
      sends += 1;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }

    await Future.wait([
      gate.run('token-bbbbbbbbbb', send),
      gate.run('token-bbbbbbbbbb', send),
    ]);
    expect(sends, 1);
  });
}
