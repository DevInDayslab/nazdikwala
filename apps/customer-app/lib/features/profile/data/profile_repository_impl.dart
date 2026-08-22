import '../../../core/network/api_client.dart';
import '../data/profile_date_utils.dart';
import '../data/profile_models.dart';
import '../repository/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<UserProfile> getMe() async {
    final body = await _apiClient.getJson('/v1/me');
    return UserProfile.fromJson(body);
  }

  @override
  Future<UserProfile> updateProfile({
    String? name,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    bool? orderUpdatesEnabled,
    bool? offersEnabled,
    bool? smsAlertsEnabled,
  }) async {
    final payload = <String, dynamic>{};
    if (name != null) payload['name'] = name;
    if (email != null && email.isNotEmpty) payload['email'] = email;
    if (gender != null && gender.isNotEmpty) payload['gender'] = gender;
    if (dateOfBirth != null) {
      payload['dateOfBirth'] = ProfileDateUtils.toApiDateOfBirth(dateOfBirth);
    }
    if (orderUpdatesEnabled != null) {
      payload['orderUpdatesEnabled'] = orderUpdatesEnabled;
    }
    if (offersEnabled != null) payload['offersEnabled'] = offersEnabled;
    if (smsAlertsEnabled != null) {
      payload['smsAlertsEnabled'] = smsAlertsEnabled;
    }

    final body = await _apiClient.patchJson('/v1/me', body: payload);
    return UserProfile.fromJson(body);
  }

  @override
  Future<List<SavedAddress>> listAddresses() async {
    final body = await _apiClient.getJson('/v1/me/addresses');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => SavedAddress.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<SavedAddress> createAddress(SavedAddress address) async {
    final body = await _apiClient.postJson(
      '/v1/me/addresses',
      body: address.toApiBody(),
    );
    return SavedAddress.fromJson(body);
  }

  @override
  Future<SavedAddress> updateAddress(SavedAddress address) async {
    final body = await _apiClient.patchJson(
      '/v1/me/addresses/${address.id}',
      body: address.toApiBody(),
    );
    return SavedAddress.fromJson(body);
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    await _apiClient.deleteJson('/v1/me/addresses/$addressId');
  }

  @override
  Future<List<FavoriteShop>> listFavorites() async {
    final body = await _apiClient.getJson('/v1/me/favorites');
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map((item) => FavoriteShop.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> addFavorite(String vendorId) async {
    await _apiClient.postJson('/v1/me/favorites/$vendorId');
  }

  @override
  Future<void> removeFavorite(String vendorId) async {
    await _apiClient.deleteJson('/v1/me/favorites/$vendorId');
  }
}
