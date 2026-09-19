import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/ads/domain/ad_placement.dart';

void main() {
  test('uses custom creative, then product photo, then shop banner', () {
    final custom = AdPlacement.fromJson({
      'id': 'ad-1',
      'campaignId': 'c-1',
      'vendorId': 'v-1',
      'adType': 'SPONSORED_VENDOR',
      'title': 'Saksham Store',
      'imageUrl': 'https://cdn.example.com/poster.jpg',
      'vendor': {
        'id': 'v-1',
        'name': 'Saksham Store',
        'coverImageUrl': 'https://cdn.example.com/shop.jpg',
      },
    });
    expect(custom.imageUrl, 'https://cdn.example.com/poster.jpg');

    final shopFallback = AdPlacement.fromJson({
      'id': 'ad-2',
      'campaignId': 'c-2',
      'vendorId': 'v-1',
      'adType': 'SPONSORED_VENDOR',
      'title': 'Saksham Store',
      'vendor': {
        'id': 'v-1',
        'coverImageUrl': 'https://cdn.example.com/shop.jpg',
      },
    });
    expect(shopFallback.imageUrl, 'https://cdn.example.com/shop.jpg');
  });
}
