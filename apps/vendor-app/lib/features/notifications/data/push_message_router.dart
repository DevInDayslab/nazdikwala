/// Maps FCM data payloads to vendor in-app destinations.
abstract final class VendorPushMessageRouter {
  static String? orderIdFromData(Map<String, String> data) {
    final orderId = data['orderId'];
    if (orderId == null || orderId.isEmpty) return null;
    return orderId;
  }
}
