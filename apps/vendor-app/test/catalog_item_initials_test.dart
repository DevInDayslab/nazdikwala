import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item.dart';
import 'package:vendor_app/features/catalog/domain/catalog_item_initials.dart';

void main() {
  test('catalogItemInitials uses first letters of words', () {
    expect(catalogItemInitials('Maggi 2-Min'), 'M2');
    expect(catalogItemInitials('Parle-G 100g'), 'P1');
    expect(catalogItemInitials('Chair'), 'CH');
  });

  test('photoUrlsForCatalogItem dedupes primary and gallery', () {
    const item = CatalogItem(
      id: 'x',
      name: 'Tea',
      priceLabel: '₹10',
      category: 'Snacks',
      isAvailable: true,
      imageUrl: '/v1/media/a',
      galleryImageUrls: ['/v1/media/a', '/v1/media/b'],
    );
    expect(photoUrlsForCatalogItem(item), ['/v1/media/a', '/v1/media/b']);
  });
}
