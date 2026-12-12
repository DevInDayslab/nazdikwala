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
    String? profileImageUrl,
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
    if (profileImageUrl != null && profileImageUrl.isNotEmpty) {
      payload['profileImageUrl'] = profileImageUrl;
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
  Future<String> uploadProfileImage(List<int> bytes) async {
    final contentType = _sniffImageMime(bytes);
    final intent = await _apiClient.postJson(
      '/v1/media/upload-intents',
      body: {
        'purpose': 'profile_image',
        'contentType': contentType,
        'byteSize': bytes.length,
      },
    );
    final uploadUrl = intent['uploadUrl'] as String? ?? '';
    if (uploadUrl.isEmpty) {
      throw StateError('Upload URL missing from media intent');
    }
    final uploaded = await _apiClient.putBytes(
      uploadUrl,
      bytes: bytes,
      contentType: contentType,
    );
    final url = (uploaded['url'] as String? ?? uploadUrl).trim();
    if (url.isEmpty) {
      throw StateError('Profile image URL missing');
    }
    return url;
  }

  @override
  Future<void> deleteAccount() async {
    await _apiClient.deleteJson('/v1/me');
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

String _sniffImageMime(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xff &&
      bytes[1] == 0xd8 &&
      bytes[2] == 0xff) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4e &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(0, 4)) == 'RIFF' &&
      String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
    return 'image/webp';
  }
  if (bytes.length >= 12 &&
      String.fromCharCodes(bytes.sublist(4, 8)) == 'ftyp') {
    return 'image/heic';
  }
  return 'image/jpeg';
}
