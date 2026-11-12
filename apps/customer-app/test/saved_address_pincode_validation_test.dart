import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/profile/presentation/profile_screens.dart';

void main() {
  test('savedAddressPincodeError rejects incomplete pincode', () {
    expect(savedAddressPincodeError('2555'), isNotNull);
    expect(savedAddressPincodeError('462001'), isNull);
    expect(savedAddressPincodeError(''), isNotNull);
  });
}
