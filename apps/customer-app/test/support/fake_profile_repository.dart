import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:customer_app/features/profile/repository/profile_repository.dart';

class FakeProfileRepository implements ProfileRepository {
  FakeProfileRepository({
    UserProfile? user,
    List<SavedAddress>? addresses,
  })  : user = user ??
            const UserProfile(
              id: 'user-1',
              phone: '+919876543210',
              name: 'Rahul Sharma',
              email: 'rahul.sharma@email.com',
            ),
        addresses = addresses ??
            const [
              SavedAddress(
                id: 'addr-1',
                label: 'Home',
                houseNumber: '24B',
                street: 'MP Nagar Zone 2',
                city: 'Bhopal',
                pincode: '462011',
                isDefault: true,
              ),
            ];

  UserProfile user;
  List<SavedAddress> addresses;
  List<FavoriteShop> favorites = [];
  String uploadedImageUrl = '/v1/media/fake-avatar/content';
  List<int>? lastUploadedBytes;

  @override
  Future<UserProfile> getMe() async => user;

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
    user = UserProfile(
      id: user.id,
      phone: user.phone,
      name: name ?? user.name,
      email: email ?? user.email,
      profileImageUrl: profileImageUrl ?? user.profileImageUrl,
      gender: gender ?? user.gender,
      dateOfBirth: dateOfBirth ?? user.dateOfBirth,
      isVerified: user.isVerified,
      isPremium: user.isPremium,
      ordersCount: user.ordersCount,
      preferences: ProfilePreferences(
        orderUpdates: orderUpdatesEnabled ?? user.preferences.orderUpdates,
        offersAndDeals: offersEnabled ?? user.preferences.offersAndDeals,
        smsAlerts: smsAlertsEnabled ?? user.preferences.smsAlerts,
      ),
    );
    return user;
  }

  @override
  Future<String> uploadProfileImage(List<int> bytes) async {
    lastUploadedBytes = bytes;
    return uploadedImageUrl;
  }

  @override
  Future<List<SavedAddress>> listAddresses() async => addresses;

  @override
  Future<SavedAddress> createAddress(SavedAddress address) async {
    final index = addresses.indexWhere((item) => item.isDuplicateOf(address));
    if (index >= 0) {
      return addresses[index];
    }
    final created = address.copyWith(
      id: address.id.isEmpty ? 'addr-${addresses.length + 1}' : address.id,
    );
    addresses = [...addresses, created];
    return created;
  }

  @override
  Future<SavedAddress> updateAddress(SavedAddress address) async {
    addresses = addresses
        .map((item) => item.id == address.id ? address : item)
        .toList();
    return address;
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    addresses = addresses.where((item) => item.id != addressId).toList();
  }

  @override
  Future<List<FavoriteShop>> listFavorites() async => favorites;

  @override
  Future<void> addFavorite(String vendorId) async {
    if (favorites.any((shop) => shop.vendorId == vendorId)) {
      return;
    }
    favorites = [
      ...favorites,
      FavoriteShop(vendorId: vendorId, name: 'Shop $vendorId'),
    ];
  }

  @override
  Future<void> removeFavorite(String vendorId) async {
    favorites =
        favorites.where((shop) => shop.vendorId != vendorId).toList();
  }

  @override
  Future<void> deleteAccount() async {}
}
