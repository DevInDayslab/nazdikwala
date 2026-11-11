import '../data/profile_models.dart';
import '../data/profile_date_utils.dart';

class UserProfile {
  const UserProfile({
    required this.id,
    required this.phone,
    this.name,
    this.email,
    this.profileImageUrl,
    this.gender,
    this.dateOfBirth,
    this.isVerified = false,
    this.isPremium = false,
    this.ordersCount = 0,
    this.preferences = const ProfilePreferences(),
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final prefs = json['preferences'] as Map<String, dynamic>? ?? {};
    return UserProfile(
      id: json['id'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      name: json['name'] as String?,
      email: json['email'] as String?,
      profileImageUrl: json['profileImageUrl'] as String?,
      gender: json['gender'] as String?,
      dateOfBirth: ProfileDateUtils.parseDateOfBirth(
        json['dateOfBirth'] as String?,
      ),
      isVerified: json['isVerified'] as bool? ?? false,
      isPremium: json['isPremium'] as bool? ?? false,
      ordersCount: (json['ordersCount'] as num?)?.toInt() ?? 0,
      preferences: ProfilePreferences(
        orderUpdates: prefs['orderUpdates'] as bool? ?? true,
        offersAndDeals: prefs['offersAndDeals'] as bool? ?? true,
        smsAlerts: prefs['smsAlerts'] as bool? ?? false,
      ),
    );
  }

  final String id;
  final String phone;
  final String? name;
  final String? email;
  final String? profileImageUrl;
  final String? gender;
  final DateTime? dateOfBirth;
  final bool isVerified;
  final bool isPremium;
  final int ordersCount;
  final ProfilePreferences preferences;
}

abstract class ProfileRepository {
  Future<UserProfile> getMe();

  Future<UserProfile> updateProfile({
    String? name,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? profileImageUrl,
    bool? orderUpdatesEnabled,
    bool? offersEnabled,
    bool? smsAlertsEnabled,
  });

  Future<String> uploadProfileImage(List<int> bytes);

  Future<List<SavedAddress>> listAddresses();

  Future<SavedAddress> createAddress(SavedAddress address);

  Future<SavedAddress> updateAddress(SavedAddress address);

  Future<void> deleteAddress(String addressId);

  Future<List<FavoriteShop>> listFavorites();

  Future<void> addFavorite(String vendorId);

  Future<void> removeFavorite(String vendorId);

  Future<void> deleteAccount();
}
