import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<ProfileState> {
  @override
  ProfileState build() {
    return ProfileState(
      addresses: List<SavedAddress>.from(ProfileMockData.initialAddresses),
      wishlist: List<WishlistItem>.from(ProfileMockData.wishlist),
      walletBalance: 650,
      transactions: List<WalletTransaction>.from(ProfileMockData.transactions),
    );
  }

  void updateEmail(String email) {
    state = state.copyWith(email: email.trim());
  }

  void updateProfileDetails({
    String? email,
    String? gender,
    DateTime? dateOfBirth,
  }) {
    state = state.copyWith(
      email: email?.trim(),
      gender: gender,
      dateOfBirth: dateOfBirth,
    );
  }

  void upgradeToPremium() {
    state = state.copyWith(isPremium: true);
  }

  void updatePreferences(ProfilePreferences preferences) {
    state = state.copyWith(preferences: preferences);
  }

  void toggleOrderUpdates(bool value) {
    state = state.copyWith(
      preferences: state.preferences.copyWith(orderUpdates: value),
    );
  }

  void toggleOffersAndDeals(bool value) {
    state = state.copyWith(
      preferences: state.preferences.copyWith(offersAndDeals: value),
    );
  }

  void toggleSmsAlerts(bool value) {
    state = state.copyWith(
      preferences: state.preferences.copyWith(smsAlerts: value),
    );
  }

  void addAddress(SavedAddress address) {
    final addresses = [...state.addresses, address];
    state = state.copyWith(
      addresses: address.isDefault
          ? _withSingleDefault(addresses, address.id)
          : addresses,
    );
  }

  void updateAddress(SavedAddress address) {
    final addresses = state.addresses
        .map((item) => item.id == address.id ? address : item)
        .toList();
    state = state.copyWith(
      addresses: address.isDefault
          ? _withSingleDefault(addresses, address.id)
          : addresses,
    );
  }

  void deleteAddress(String addressId) {
    final addresses = state.addresses
        .where((item) => item.id != addressId)
        .toList();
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

  void setDefaultAddress(String addressId) {
    state = state.copyWith(
      addresses: _withSingleDefault(state.addresses, addressId),
    );
  }

  void removeWishlistItem(String itemId) {
    state = state.copyWith(
      wishlist: state.wishlist.where((item) => item.id != itemId).toList(),
    );
  }

  bool isWishlisted(String productId) {
    return state.wishlist.any((item) => item.productId == productId);
  }

  /// Returns true when the product was added, false when it was removed.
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

  List<SavedAddress> _withSingleDefault(
    List<SavedAddress> addresses,
    String defaultId,
  ) {
    return addresses
        .map((item) => item.copyWith(isDefault: item.id == defaultId))
        .toList();
  }
}
