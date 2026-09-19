import 'package:customer_app/features/visual_search/data/visual_search_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses a visual search match without isSponsored', () {
    final match = VisualSearchMatch.fromJson({
      'productId': 'p1',
      'vendorId': 'v1',
      'name': 'Amul Taaza',
      'confidence': 0.9,
    });
    expect(match.isSponsored, isFalse);
    expect(match.imageUrl, isNull);
  });

  test('parses a sponsored visual search match', () {
    final match = VisualSearchMatch.fromJson({
      'productId': 'p1',
      'vendorId': 'v1',
      'name': 'Amul Taaza',
      'confidence': 0.95,
      'imageUrl': '/v1/media/x/content',
      'isSponsored': true,
    });
    expect(match.isSponsored, isTrue);
    expect(match.imageUrl, '/v1/media/x/content');
  });
}
