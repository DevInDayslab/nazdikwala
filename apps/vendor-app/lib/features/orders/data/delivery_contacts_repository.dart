import '../../../core/network/api_client.dart';
import '../domain/vendor_delivery_contact.dart';

class DeliveryContactsRepository {
  DeliveryContactsRepository(this._client);

  final ApiClient _client;

  Future<List<VendorDeliveryContact>> list() async {
    final response = await _client.getJson('/v1/vendors/me/delivery-contacts');
    final data = response['data'];
    if (data is! List) return const [];
    return [
      for (final entry in data)
        if (entry is Map<String, dynamic>)
          VendorDeliveryContact.fromJson(entry),
    ];
  }
}
