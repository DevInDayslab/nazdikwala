class VendorNotificationPreferences {
  const VendorNotificationPreferences({
    this.newOrderPushNotifications = true,
    this.newOrderInAppPopups = true,
  });

  final bool newOrderPushNotifications;
  final bool newOrderInAppPopups;

  VendorNotificationPreferences copyWith({
    bool? newOrderPushNotifications,
    bool? newOrderInAppPopups,
  }) {
    return VendorNotificationPreferences(
      newOrderPushNotifications:
          newOrderPushNotifications ?? this.newOrderPushNotifications,
      newOrderInAppPopups: newOrderInAppPopups ?? this.newOrderInAppPopups,
    );
  }

  Map<String, dynamic> toJson() => {
        'newOrderPushNotifications': newOrderPushNotifications,
        'newOrderInAppPopups': newOrderInAppPopups,
      };

  factory VendorNotificationPreferences.fromJson(Map<String, dynamic> json) {
    return VendorNotificationPreferences(
      newOrderPushNotifications:
          json['newOrderPushNotifications'] as bool? ?? true,
      newOrderInAppPopups: json['newOrderInAppPopups'] as bool? ?? true,
    );
  }
}
