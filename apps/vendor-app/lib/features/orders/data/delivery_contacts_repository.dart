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

  Future<VendorDeliveryContact> create({
    required String name,
    required String phone,
  }) async {
    final response = await _client.postJson(
      '/v1/vendors/me/delivery-contacts',
      body: {'name': name, 'phone': phone},
    );
    final data = response['data'] ?? response;
    if (data is Map<String, dynamic>) {
      return VendorDeliveryContact.fromJson(data);
    }
    throw StateError('Invalid delivery contact response');
  }

  Future<VendorDeliveryContact> update({
    required String contactId,
    required String name,
    required String phone,
  }) async {
    final response = await _client.patchJson(
      '/v1/vendors/me/delivery-contacts/$contactId',
      body: {'name': name, 'phone': phone},
    );
    final data = response['data'] ?? response;
    if (data is Map<String, dynamic>) {
      return VendorDeliveryContact.fromJson(data);
    }
    throw StateError('Invalid delivery contact response');
  }

  Future<void> delete(String contactId) async {
    await _client.deleteJson('/v1/vendors/me/delivery-contacts/$contactId');
  }
}
