import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/integrations/billing_baba/domain/billing_baba_pairing_parser.dart';

void main() {
  test('parses v5.3 structured pairing token', () {
    const id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
    final token = base64Url.encode(
      utf8.encode('{"v":1,"c":"$id","p":"123456"}'),
    );
    final material = BillingBabaPairingMaterial.parseQrPayload(
      'billingbaba://pairing/v1/$token',
    );
    expect(material?.linkChallengeId, id);
    expect(material?.challengeCode, '123456');
  });

  test('parses billing baba deep link with code', () {
    const id = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
    final material = BillingBabaPairingMaterial.parseQrPayload(
      'billingbaba://integration-link/$id?code=123456',
    );
    expect(material?.linkChallengeId, id);
    expect(material?.challengeCode, '123456');
  });

  test('parses six digit code only', () {
    final material = BillingBabaPairingMaterial.parseQrPayload('123456');
    expect(material?.challengeCode, '123456');
    expect(material?.linkChallengeId, isNull);
  });
}
