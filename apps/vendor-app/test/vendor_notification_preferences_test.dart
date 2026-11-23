import 'package:flutter_test/flutter_test.dart';
import 'package:vendor_app/features/store/domain/vendor_notification_preferences.dart';

void main() {
  test('defaults enable push and in-app pop-ups', () {
    const prefs = VendorNotificationPreferences();
    expect(prefs.newOrderPushNotifications, isTrue);
    expect(prefs.newOrderInAppPopups, isTrue);
  });

  test('json round-trip preserves flags', () {
    const prefs = VendorNotificationPreferences(
      newOrderPushNotifications: false,
      newOrderInAppPopups: true,
    );
    final restored = VendorNotificationPreferences.fromJson(prefs.toJson());
    expect(restored.newOrderPushNotifications, isFalse);
    expect(restored.newOrderInAppPopups, isTrue);
  });
}
