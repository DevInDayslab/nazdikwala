import 'package:customer_app/features/auth/application/session_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('session expired exception has a user-friendly message', () {
    expect(
      const SessionExpiredException().toString(),
      'Your session expired. Please sign in again.',
    );
  });
}
