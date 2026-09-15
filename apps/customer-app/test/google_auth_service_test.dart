import 'package:customer_app/features/auth/services/google_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('GoogleAuthFailure exposes message', () {
    const failure = GoogleAuthFailure('Enter your mobile number');
    expect(failure.toString(), 'Enter your mobile number');
  });

  test('GoogleSignInResult keeps id token', () {
    const result = GoogleSignInResult(
      idToken: 'tok',
      displayName: 'Ada',
      email: 'ada@example.com',
    );
    expect(result.idToken, 'tok');
    expect(result.displayName, 'Ada');
    expect(result.email, 'ada@example.com');
  });
}
