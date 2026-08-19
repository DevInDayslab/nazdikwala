import 'package:customer_app/features/search/data/shop_qr_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads a plain shop id from a QR payload', () {
    expect(shopIdFromQrPayload('shiv-electronics'), 'shiv-electronics');
  });

  test('reads a shop id from a Nazdikwala shop URL', () {
    expect(
      shopIdFromQrPayload('https://nazdikwala.app/home/shops/shiv-electronics'),
      'shiv-electronics',
    );
  });

  test('ignores blank payloads', () {
    expect(shopIdFromQrPayload('   '), isNull);
  });
}
