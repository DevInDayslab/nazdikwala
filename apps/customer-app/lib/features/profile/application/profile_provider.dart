import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';
import '../data/profile_repository_impl.dart';
import '../repository/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(ref.watch(apiClientProvider));
});

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<ProfileState> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);

  @override
  ProfileState build() {
    return ProfileState(
      wishlist: List<WishlistItem>.from(ProfileMockData.wishlist),
      walletBalance: 650,
      transactions: List<WalletTransaction>.from(ProfileMockData.transactions),
    );
  }

  void _applyUserProfile(UserProfile profile) {
    state = state.copyWith(
      userId: profile.id,
      name: profile.name ?? '',
      phone: profile.phone,
      email: profile.email ?? '',
      profileImageUrl: profile.profileImageUrl,
      gender: profile.gender ?? '',
      dateOfBirth: profile.dateOfBirth,
      isPremium: profile.isPremium,
      preferences: profile.preferences,
      isLoaded: true,
      isLoading: false,
      errorMessage: null,
    );
  }

  Future<void> loadProfile({bool force = false}) async {
    if (!AppConfig.useApi) return;
    if (!force && state.isLoading) return;

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final profile = await _repository.getMe();
      final addresses = await _repository.listAddresses();
      _applyUserProfile(profile);
      state = state.copyWith(addresses: addresses);
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _errorMessage(error),
      );
    }
  }

  Future<void> updateName(String name) async {
    if (!AppConfig.useApi) {
      state = state.copyWith(name: name.trim());
      return;
    }

    final profile = await _repository.updateProfile(name: name.trim());
    _applyUserProfile(profile);
  }

  Future<void> saveProfileDetails({
    required String name,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? city,
  }) async {
    if (!AppConfig.useApi) {
      state = state.copyWith(
        name: name.trim(),
        email: email?.trim() ?? state.email,
        gender: gender ?? state.gender,
        dateOfBirth: dateOfBirth ?? state.dateOfBirth,
      );
      return;
    }

    final profile = await _repository.updateProfile(
      name: name.trim(),
      email: email?.trim(),
      gender: gender,
      dateOfBirth: dateOfBirth,
    );
    _applyUserProfile(profile);

    if (city != null && city.trim().isNotEmpty) {
      await _upsertDefaultCity(city.trim());
    }
  }

  Future<void> _upsertDefaultCity(String city) async {
    SavedAddress? defaultAddress;
    for (final address in state.addresses) {
      if (address.isDefault) {
        defaultAddress = address;
        break;
      }
    }
    defaultAddress ??=
        state.addresses.isNotEmpty ? state.addresses.first : null;

    if (defaultAddress != null) {
      if (defaultAddress.city == city) return;
      final updated = await _repository.updateAddress(
        defaultAddress.copyWith(city: city),
      );
      state = state.copyWith(
        addresses: state.addresses
            .map((address) => address.id == updated.id ? updated : address)
            .toList(),
      );
      return;
    }

    final onboarding = ref.read(onboardingProvider);
    final created = await _repository.createAddress(
      SavedAddress(
        id: '',
        label: onboarding.addressLabel.isNotEmpty
            ? onboarding.addressLabel
            : 'Home',
        houseNumber: onboarding.houseNumber,
        street: onboarding.street.isNotEmpty ? onboarding.street : city,
        city: city,
        pincode: onboarding.pincode.isNotEmpty ? onboarding.pincode : '000000',
        isDefault: true,
      ),
    );
    state = state.copyWith(addresses: [created]);
  }

  String _errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return error.toString().replaceFirst('Exception: ', '');
  }

  Future<void> createAddressFromOnboarding({
    required String houseNumber,
    required String street,
    required String city,
    required String pincode,
    required String addressLabel,
  }) async {
    final localAddress = SavedAddress(
      id: '',
      label: addressLabel,
      houseNumber: houseNumber,
      street: street,
      city: city,
      pincode: pincode,
      isDefault: true,
    );

    if (!AppConfig.useApi) {
      addAddress(localAddress);
      return;
    }

    final created = await _repository.createAddress(localAddress);
    state = state.copyWith(
      addresses: _withSingleDefault([...state.addresses, created], created.id),
    );
  }

  Future<void> updateNotificationPreferences({
    bool? orderUpdates,
    bool? offersAndDeals,
    bool? smsAlerts,
  }) async {
    final nextPreferences = state.preferences.copyWith(
      orderUpdates: orderUpdates,
      offersAndDeals: offersAndDeals,
      smsAlerts: smsAlerts,
    );
    state = state.copyWith(preferences: nextPreferences);

    if (!AppConfig.useApi) return;

    final profile = await _repository.updateProfile(
      orderUpdatesEnabled: orderUpdates,
      offersEnabled: offersAndDeals,
      smsAlertsEnabled: smsAlerts,
    );
    _applyUserProfile(profile);
  }

  Future<void> toggleOrderUpdates(bool value) {
    return updateNotificationPreferences(orderUpdates: value);
  }

  Future<void> toggleOffersAndDeals(bool value) {
    return updateNotificationPreferences(offersAndDeals: value);
  }

  Future<void> toggleSmsAlerts(bool value) {
    return updateNotificationPreferences(smsAlerts: value);
  }

  Future<void> addAddress(SavedAddress address) async {
    if (!AppConfig.useApi) {
      final addresses = [...state.addresses, address];
      state = state.copyWith(
        addresses: address.isDefault
            ? _withSingleDefault(addresses, address.id)
            : addresses,
      );
      return;
    }

    final created = await _repository.createAddress(address);
    final addresses = [...state.addresses, created];
    state = state.copyWith(
      addresses: created.isDefault
          ? _withSingleDefault(addresses, created.id)
          : addresses,
    );
  }

  Future<void> updateAddress(SavedAddress address) async {
    if (!AppConfig.useApi) {
      final addresses = state.addresses
          .map((item) => item.id == address.id ? address : item)
          .toList();
      state = state.copyWith(
        addresses: address.isDefault
            ? _withSingleDefault(addresses, address.id)
            : addresses,
      );
      return;
    }

    final updated = await _repository.updateAddress(address);
    final addresses = state.addresses
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
    state = state.copyWith(
      addresses: updated.isDefault
          ? _withSingleDefault(addresses, updated.id)
          : addresses,
    );
  }

  Future<void> deleteAddress(String addressId) async {
    if (!AppConfig.useApi) {
      _deleteAddressLocally(addressId);
      return;
    }

    await _repository.deleteAddress(addressId);
    _deleteAddressLocally(addressId);
  }

  Future<void> setDefaultAddress(String addressId) async {
    final address = state.addresses.firstWhere(
      (item) => item.id == addressId,
      orElse: () => throw StateError('Address not found'),
    );

    if (!AppConfig.useApi) {
      state = state.copyWith(
        addresses: _withSingleDefault(state.addresses, addressId),
      );
      return;
    }

    await updateAddress(address.copyWith(isDefault: true));
  }

  void upgradeToPremium() {
    state = state.copyWith(isPremium: true);
  }

  void removeWishlistItem(String itemId) {
    state = state.copyWith(
      wishlist: state.wishlist.where((item) => item.id != itemId).toList(),
    );
  }

  bool isWishlisted(String productId) {
    return state.wishlist.any((item) => item.productId == productId);
  }

  bool toggleWishlist(WishlistItem item) {
    final exists = state.wishlist.any(
      (entry) => entry.productId == item.productId,
    );
    if (exists) {
      state = state.copyWith(
        wishlist: state.wishlist
            .where((entry) => entry.productId != item.productId)
            .toList(),
      );
      return false;
    }
    state = state.copyWith(wishlist: [...state.wishlist, item]);
    return true;
  }

  void reset() {
    state = ProfileState(
      wishlist: List<WishlistItem>.from(ProfileMockData.wishlist),
      walletBalance: 650,
      transactions: List<WalletTransaction>.from(ProfileMockData.transactions),
    );
  }

  void _deleteAddressLocally(String addressId) {
    final addresses =
        state.addresses.where((item) => item.id != addressId).toList();
    if (addresses.isEmpty) {
      state = state.copyWith(addresses: addresses);
      return;
    }

    final hasDefault = addresses.any((item) => item.isDefault);
    if (!hasDefault) {
      addresses[0] = addresses[0].copyWith(isDefault: true);
    }
    state = state.copyWith(addresses: addresses);
  }

  List<SavedAddress> _withSingleDefault(
    List<SavedAddress> addresses,
    String defaultId,
  ) {
    return addresses
        .map((item) => item.copyWith(isDefault: item.id == defaultId))
        .toList();
  }
}
