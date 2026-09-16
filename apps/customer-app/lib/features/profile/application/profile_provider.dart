import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/device_config.dart';
import '../../../core/location/location_provider.dart';
import '../../../core/network/api_client.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/application/orders_repository_provider.dart';
import '../../orders/data/orders_mock_data.dart';
import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';
import '../data/profile_repository_impl.dart';
import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';
import '../data/wishlist_local_store.dart';
import '../repository/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepositoryImpl(ref.watch(apiClientProvider));
});

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(ref.watch(apiClientProvider));
});

final profileProvider = NotifierProvider<ProfileNotifier, ProfileState>(
  ProfileNotifier.new,
);

class ProfileNotifier extends Notifier<ProfileState> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);
  WalletRepository get _walletRepository => ref.read(walletRepositoryProvider);

  @override
  ProfileState build() {
    final saved = _readSavedWishlist();
    if (AppConfig.useApi) {
      return ProfileState(wishlist: saved ?? const []);
    }
    return ProfileState(
      name: 'Rahul Sharma',
      phone: '+919876543210',
      email: 'rahul.sharma@email.com',
      addresses: List<SavedAddress>.from(ProfileMockData.initialAddresses),
      wishlist: saved ?? List<WishlistItem>.from(ProfileMockData.wishlist),
      walletBalance: 650,
      transactions: List<WalletTransaction>.from(ProfileMockData.transactions),
      ordersCount:
          OrdersMockData.activeOrders.length + OrdersMockData.pastOrders.length,
      isLoaded: true,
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
      var profile = await _repository.getMe();
      profile = await _ensureProfileDetails(profile);

      var addresses = await _repository.listAddresses();
      addresses = await _ensureDefaultAddress(addresses);

      var favorites = await _repository.listFavorites();
      favorites = await _ensureFavorites(favorites);

      final ordersCount = await _loadOrdersCount();
      final wallet = await _loadWallet();

      _applyUserProfile(profile);
      state = state.copyWith(
        addresses: addresses,
        favorites: favorites,
        ordersCount: ordersCount,
        walletBalance: wallet.balanceRupees,
        transactions: wallet.transactions,
      );
      await refreshSubscription();
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: _errorMessage(error),
      );
    }
  }

  Future<UserProfile> _ensureProfileDetails(UserProfile profile) async {
    final onboarding = ref.read(onboardingProvider);
    final needsName =
        (profile.name == null || profile.name!.trim().isEmpty) &&
        onboarding.fullName.trim().isNotEmpty;

    if (!needsName) {
      return profile;
    }

    return _repository.updateProfile(name: onboarding.fullName.trim());
  }

  Future<List<SavedAddress>> _ensureDefaultAddress(
    List<SavedAddress> addresses,
  ) async {
    if (addresses.isNotEmpty) {
      return addresses;
    }

    final onboarding = ref.read(onboardingProvider);
    final city = onboarding.city.trim().isNotEmpty
        ? onboarding.city.trim()
        : 'Nearby';
    final street = onboarding.street.trim().isNotEmpty
        ? onboarding.street.trim()
        : 'Near you';
    final houseNumber = onboarding.houseNumber.trim();
    final pincode = onboarding.pincode.trim().isNotEmpty
        ? onboarding.pincode.trim()
        : '000000';
    final label = onboarding.addressLabel.trim().isNotEmpty
        ? onboarding.addressLabel.trim()
        : 'Home';

    final coords = DeviceConfig.hasDevFixedLocation
        ? (
            lat: DeviceConfig.devFixedLat!,
            lng: DeviceConfig.devFixedLng!,
          )
        : (
            lat: ref.read(currentCoordinatesProvider).latitude,
            lng: ref.read(currentCoordinatesProvider).longitude,
          );

    final created = await _repository.createAddress(
      SavedAddress(
        id: '',
        label: label,
        houseNumber: houseNumber,
        street: street,
        city: city,
        pincode: pincode,
        isDefault: true,
        latitude: coords.lat,
        longitude: coords.lng,
      ),
    );
    return [created];
  }

  Future<List<FavoriteShop>> _ensureFavorites(
    List<FavoriteShop> favorites,
  ) async {
    if (favorites.isNotEmpty) {
      return favorites;
    }

    try {
      final discovery = await ref.read(
        discoveryResultProvider(shopsDiscoveryParams).future,
      );
      final vendors = discovery.vendors.take(3).toList();
      if (vendors.isEmpty) {
        return favorites;
      }

      for (final vendor in vendors) {
        await _repository.addFavorite(vendor.id);
      }
      return _repository.listFavorites();
    } on Object {
      return favorites;
    }
  }

  Future<int> _loadOrdersCount() async {
    final onboarding = ref.read(onboardingProvider);
    if (!onboarding.isAuthenticated) {
      return 0;
    }

    try {
      await ref.read(ordersProvider.notifier).refresh();
      final active = ref.read(ordersProvider).activeOrders.length;
      final past = await ref.read(ordersRepositoryProvider).listPastOrders();
      return active + past.length;
    } on Object {
      return 0;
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

  Future<void> addFavorite(String vendorId, {String? name}) async {
    if (!AppConfig.useApi) {
      if (state.favorites.any((item) => item.vendorId == vendorId)) {
        return;
      }
      state = state.copyWith(
        favorites: [
          ...state.favorites,
          FavoriteShop(vendorId: vendorId, name: name ?? 'Shop'),
        ],
      );
      return;
    }

    await _repository.addFavorite(vendorId);
    if (state.favorites.any((item) => item.vendorId == vendorId)) {
      return;
    }
    state = state.copyWith(
      favorites: [
        ...state.favorites,
        FavoriteShop(vendorId: vendorId, name: name ?? 'Shop'),
      ],
    );
  }

  Future<void> removeFavorite(String vendorId) async {
    if (!AppConfig.useApi) {
      state = state.copyWith(
        favorites: state.favorites
            .where((item) => item.vendorId != vendorId)
            .toList(),
      );
      return;
    }

    await _repository.removeFavorite(vendorId);
    state = state.copyWith(
      favorites: state.favorites
          .where((item) => item.vendorId != vendorId)
          .toList(),
    );
  }

  Future<CustomerWallet> _loadWallet() async {
    try {
      return await _walletRepository.getWallet();
    } catch (_) {
      return const CustomerWallet(balanceRupees: 0);
    }
  }

  Future<void> refreshWallet() async {
    if (!AppConfig.useApi) {
      return;
    }
    final wallet = await _loadWallet();
    state = state.copyWith(
      walletBalance: wallet.balanceRupees,
      transactions: wallet.transactions,
    );
  }

  Future<WalletTopUpSession> createWalletTopUp(int amountRupees) {
    return _walletRepository.createTopUp(amountRupees * 100);
  }

  Future<void> confirmWalletTopUp({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final wallet = await _walletRepository.verifyTopUp(
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );
    state = state.copyWith(
      walletBalance: wallet.balanceRupees,
      transactions: wallet.transactions,
    );
  }

  Future<PremiumCheckoutSession> startPremiumCheckout() {
    return _walletRepository.startPremium();
  }

  Future<void> confirmPremiumCheckout({
    required String razorpaySubscriptionId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final status = await _walletRepository.verifyPremium(
      razorpaySubscriptionId: razorpaySubscriptionId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );
    state = state.copyWith(
      isPremium: status.isPremium,
      premiumPlanName: status.planName,
      premiumStatus: status.status,
      premiumExpiresAt: status.expiresAt,
    );
    await loadProfile(force: true);
  }

  Future<void> applyPremiumFromServer() async {
    await loadProfile(force: true);
  }

  Future<void> refreshSubscription() async {
    if (!AppConfig.useApi) {
      return;
    }
    final status = await _walletRepository.getSubscription();
    state = state.copyWith(
      isPremium: status.isPremium,
      premiumPlanName: status.planName,
      premiumStatus: status.status,
      premiumExpiresAt: status.expiresAt,
    );
  }

  Future<void> cancelPremiumSubscription() async {
    await _walletRepository.cancelPremium();
    await refreshSubscription();
    await loadProfile(force: true);
  }

  void addMockWalletTopUp(int rupees) {
    if (AppConfig.useApi) {
      return;
    }
    state = state.copyWith(
      walletBalance: state.walletBalance + rupees,
      transactions: [
        WalletTransaction(
          id: 'txn-${DateTime.now().millisecondsSinceEpoch}',
          title: 'Wallet top-up',
          date: DateTime.now(),
          amount: rupees,
        ),
        ...state.transactions,
      ],
    );
  }

  void upgradeToPremium() {
    if (AppConfig.useApi) {
      return;
    }
    state = state.copyWith(isPremium: true);
  }

  void removeWishlistItem(String itemId) {
    state = state.copyWith(
      wishlist: state.wishlist.where((item) => item.id != itemId).toList(),
    );
    _persistWishlist();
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
      _persistWishlist();
      return false;
    }
    state = state.copyWith(wishlist: [...state.wishlist, item]);
    _persistWishlist();
    return true;
  }

  List<WishlistItem>? _readSavedWishlist() {
    try {
      return ref.read(wishlistLocalStoreProvider).load();
    } catch (_) {
      return null;
    }
  }

  void _persistWishlist() {
    try {
      ref.read(wishlistLocalStoreProvider).save(state.wishlist);
    } catch (_) {
      // Tests without SharedPreferences keep an in-memory wishlist.
    }
  }

  void reset() {
    if (AppConfig.useApi) {
      state = const ProfileState();
      return;
    }
    state = ProfileState(
      wishlist: List<WishlistItem>.from(ProfileMockData.wishlist),
      walletBalance: 650,
      transactions: List<WalletTransaction>.from(ProfileMockData.transactions),
      ordersCount:
          OrdersMockData.activeOrders.length + OrdersMockData.pastOrders.length,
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
