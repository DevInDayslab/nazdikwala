import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/integrations/billing_baba/presentation/billing_baba_catalog_import_dialog.dart';

void main() {
  test('import count prefers created list over imported_count', () {
    expect(
      billingBabaCatalogImportCount(
        {'imported_count': 0, 'created': [1, 2, 3]},
        10,
      ),
      3,
    );
    expect(
      billingBabaCatalogImportCount({'imported_count': 5}, 10),
      5,
    );
    expect(billingBabaCatalogImportCount({}, 10), 10);
  });

  test('fromJson coerces numeric billing_baba_item_id to string', () {
    final row = BillingBabaCatalogImportCandidate.fromJson({
      'billing_baba_item_id': 99123,
      'name': 'Rice 1kg',
      'suggested_price_minor': 12000,
      'suggested_mrp_minor': 15000,
      'image_url': '/v1/media/00000000-0000-4000-8000-000000000001/content',
    });
    expect(row.billingBabaItemId, '99123');
    expect(row.imageUrl, isNotNull);
    expect(row.suggestedPriceMinor, 12000);
  });
}