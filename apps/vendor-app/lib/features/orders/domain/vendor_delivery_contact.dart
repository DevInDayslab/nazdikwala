class VendorDeliveryContact {
  const VendorDeliveryContact({
    required this.id,
    required this.name,
    required this.phone,
  });

  final String id;
  final String name;
  final String phone;

  factory VendorDeliveryContact.fromJson(Map<String, dynamic> json) {
    return VendorDeliveryContact(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
    );
  }
}
