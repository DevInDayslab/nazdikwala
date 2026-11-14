import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/integrations/billing_baba/presentation/billing_baba_catalog_import_dialog.dart';

void main() {
  test('fromJson coerces numeric billing_baba_item_id to string', () {
    final row = BillingBabaCatalogImportCandidate.fromJson({
      'billing_baba_item_id': 99123,
      'name': 'Rice 1kg',
      'suggested_price_minor': 12000,
      'suggested_mrp_minor': 15000,
    });
    expect(row.billingBabaItemId, '99123');
    expect(row.suggestedPriceMinor, 12000);
  });
}