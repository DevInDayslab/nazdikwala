import 'dart:convert';

import 'package:customer_app/core/auth/access_token_lifetime.dart';
import 'package:flutter_test/flutter_test.dart';

String fakeJwt({required int exp}) {
  final header = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}'));
  final payload = base64Url.encode(utf8.encode('{"exp":$exp,"sub":"u1"}'));
  return '$header.$payload.sig';
}

void main() {
  test('accessTokenNeedsRefresh is true when exp is in the past', () {
    final past = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 - 60;
    expect(accessTokenNeedsRefresh(fakeJwt(exp: past)), isTrue);
  });

  test('accessTokenNeedsRefresh is false when exp is far in the future', () {
    final future =
        DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + 3600;
    expect(accessTokenNeedsRefresh(fakeJwt(exp: future)), isFalse);
  });
}
