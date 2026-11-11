import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SavedAddress treats matching lines as duplicates', () {
    const a = SavedAddress(
      id: '1',
      label: 'Home',
      houseNumber: '24B',
      street: 'Arera Colony',
      city: 'Bhopal',
      pincode: '462016',
    );
    const b = SavedAddress(
      id: '2',
      label: 'Work',
      houseNumber: ' 24b ',
      street: 'Arera Colony',
      city: 'BHOPAL',
      pincode: '462016',
    );

    expect(a.isDuplicateOf(b), isTrue);
    expect(SavedAddress.dedupe([a, b]), hasLength(1));
  });
}
