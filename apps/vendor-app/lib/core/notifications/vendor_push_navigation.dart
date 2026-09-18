typedef VendorPushTapHandler = void Function(Map<String, String> payload);

class VendorPushNavigation {
  VendorPushNavigation._();

  static VendorPushTapHandler? onTap;
  static VendorPushTapHandler? onForeground;
}
