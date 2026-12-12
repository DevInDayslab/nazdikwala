import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_url_resolver.dart';
import '../../discovery/application/discovery_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/data/orders_local_store.dart';
import '../../orders/data/orders_mock_data.dart';
import '../data/profile_mock_data.dart';
import '../data/profile_models.dart';
import '../data/profile_repository_impl.dart';
import '../data/wallet_models.dart';
import '../data/wallet_repository.dart';
import '../data/profile_photo_local_store.dart';
import '../data/wallet_local_store.dart';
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

final isPremiumProvider = Provider<bool>(
  (ref) => ref.watch(profileProvider.select((state) => state.isPremium)),
);

final profileAddressesProvider = Provider<List<SavedAddress>>(
  (ref) => ref.watch(profileProvider.select((state) => state.addresses)),
);

class ProfileNotifier extends Notifier<ProfileState> {
  ProfileRepository get _repository => ref.read(profileRepositoryProvider);
  WalletRepository get _walletRepository => ref.read(walletRepositoryProvider);

  @override
  ProfileState build() {
    final saved = _readSavedWishlist();
    if (AppConfig.useApi) {
      final cachedWallet = _readCachedWallet();
      final cachedPhoto = _readCachedProfilePhoto();
      return ProfileState(
        wishlist: saved ?? const [],
        userId: cachedWallet?.userId ?? cachedPhoto?.userId ?? '',
        profileImageUrl: cachedPhoto?.displayUrl,
        walletBalance: cachedWallet?.balanceRupees ?? 0,
        transactions: cachedWallet?.transactions ?? const [],
      );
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
      ordersCount: profile.ordersCount,
      isLoaded: true,
      isLoading: false,
      errorMessage: null,
    );
    unawaited(_syncProfilePhotoCache(profile.id, profile.profileImageUrl));
  }

  Future<void> loadProfile({bool force = false}) async {
    if (!AppConfig.useApi) return;
    if (!force && state.isLoading) return;

    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      var profile = await _repository.getMe();
      profile = await _ensureProfileDetails(profile);
      _applyUserProfile(profile);
      await _prepareWalletSession(profile.id);
      await _prepareOrdersSession(profile.id);
      await _prepareProfilePhotoSession(profile.id);

      final secondary = await Future.wait<dynamic>([
        _repository.listAddresses(),
        _repository.listFavorites(),
        _fetchWallet(),
      ]);
      final addresses = secondary[0] as List<SavedAddress>;
      final favorites = secondary[1] as List<FavoriteShop>;
      final wallet = secondary[2] as CustomerWallet?;

      state = state.copyWith(
        addresses: SavedAddress.dedupe(addresses),
        favorites: favorites,
      );
      if (wallet != null) {
        _applyWalletToState(wallet);
        unawaited(_persistWallet(profile.id, wallet));
      }
      unawaited(_seedFavoritesIfEmpty(favorites));
      unawaited(refreshSubscription());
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

  Future<void> refreshAddresses() async {
    if (!AppConfig.useApi) return;
    try {
      final addresses = await _repository.listAddresses();
      state = state.copyWith(addresses: SavedAddress.dedupe(addresses));
    } catch (error) {
      state = state.copyWith(errorMessage: _errorMessage(error));
    }
  }

  Future<void> _seedFavoritesIfEmpty(List<FavoriteShop> favorites) async {
    if (favorites.isNotEmpty) return;
    final seeded = await _ensureFavorites(favorites);
    if (seeded.length != favorites.length) {
      state = state.copyWith(favorites: seeded);
    }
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

  void recordPlacedOrder() {
    state = state.copyWith(ordersCount: state.ordersCount + 1);
  }

  Future<void> refreshOrdersCount() async {
    if (!AppConfig.useApi) return;
    try {
      final profile = await _repository.getMe();
      state = state.copyWith(ordersCount: profile.ordersCount);
    } on Object {
      // Keep the last known count if /v1/me is unavailable.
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

  Future<void> updateProfileImage(List<int> bytes) async {
    if (bytes.isEmpty) {
      throw StateError('Choose a photo first');
    }
    if (!AppConfig.useApi) {
      state = state.copyWith(profileImageUrl: 'local-preview');
      return;
    }
    final url = await _repository.uploadProfileImage(bytes);
    final profile = await _repository.updateProfile(profileImageUrl: url);
    _applyUserProfile(profile);
    unawaited(
      _persistProfilePhoto(
        profile.id,
        profile.profileImageUrl,
        imageBytes: bytes,
      ),
    );
  }

  Future<void> saveProfileDetails({
    required String name,
    String? email,
    String? gender,
    DateTime? dateOfBirth,
    String? city,
  }) async {
    state = state.copyWith(
      name: name.trim(),
      email: email?.trim() ?? state.email,
      gender: gender ?? state.gender,
      dateOfBirth: dateOfBirth ?? state.dateOfBirth,
    );
    if (!AppConfig.useApi) {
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
    defaultAddress ??= state.addresses.isNotEmpty
        ? state.addresses.first
        : null;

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
    }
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
    final onboarding = ref.read(onboardingProvider);
    final localAddress = SavedAddress(
      id: '',
      label: addressLabel,
      houseNumber: houseNumber,
      street: street,
      city: city,
      pincode: pincode,
      isDefault: true,
      latitude: onboarding.latitude,
      longitude: onboarding.longitude,
    );

    await addAddress(localAddress);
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
    final duplicate = _findDuplicateAddress(address);
    if (duplicate != null) {
      if (address.isDefault && !duplicate.isDefault) {
        await setDefaultAddress(duplicate.id);
      }
      return;
    }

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
    if (state.addresses.any((item) => item.id == created.id)) {
      if (address.isDefault && !created.isDefault) {
        await setDefaultAddress(created.id);
      }
      return;
    }
    final addresses = SavedAddress.dedupe([...state.addresses, created]);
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
    if (state.addresses.length <= 1) {
      throw Exception('Keep at least one address. Add another one first.');
    }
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

  Future<CustomerWallet?> _fetchWallet() async {
    try {
      return await _walletRepository.getWallet();
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshWallet() async {
    if (!AppConfig.useApi) {
      return;
    }
    final wallet = await _fetchWallet();
    if (wallet == null) {
      return;
    }
    _applyWalletToState(wallet);
    final userId = state.userId;
    if (userId.isNotEmpty) {
      unawaited(_persistWallet(userId, wallet));
    }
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
    _applyWalletToState(wallet);
    final userId = state.userId;
    if (userId.isNotEmpty) {
      unawaited(_persistWallet(userId, wallet));
    }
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
    _applySubscription(status);
    await loadProfile(force: true);
  }

  Future<void> payPremiumWithWallet() async {
    if (!AppConfig.useApi) {
      upgradeToPremium(provider: 'WALLET');
      return;
    }
    final status = await _walletRepository.payPremiumWithWallet();
    _applySubscription(status);
    await refreshWallet();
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
    _applySubscription(status);
  }

  void _applySubscription(PremiumSubscriptionStatus status) {
    state = state.copyWith(
      isPremium: status.isPremium,
      premiumPlanName: status.planName,
      premiumStatus: status.status,
      premiumProvider: status.provider,
      premiumStartsAt: status.startsAt,
      premiumExpiresAt: status.expiresAt,
      premiumPriceMinor: status.priceMinor,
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

  void upgradeToPremium({String provider = 'RAZORPAY'}) {
    if (AppConfig.useApi) {
      return;
    }
    final now = DateTime.now();
    state = state.copyWith(
      isPremium: true,
      premiumPlanName: 'Gloxal Premium',
      premiumStatus: 'ACTIVE',
      premiumProvider: provider,
      premiumStartsAt: now,
      premiumExpiresAt: DateTime(now.year, now.month + 1, now.day),
      premiumPriceMinor: 9900,
    );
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

  CachedCustomerWallet? _readCachedWallet() {
    try {
      return ref.read(walletLocalStoreProvider).loadForActiveSession();
    } catch (_) {
      return null;
    }
  }

  Future<void> _prepareWalletSession(String userId) async {
    if (userId.isEmpty) return;
    try {
      await ref.read(walletLocalStoreProvider).prepareSessionUser(userId);
    } catch (_) {
      // SharedPreferences may be unavailable in tests.
    }
  }

  Future<void> _prepareOrdersSession(String userId) async {
    if (userId.isEmpty) return;
    try {
      await ref.read(ordersLocalStoreProvider).prepareSessionUser(userId);
    } catch (_) {
      // SharedPreferences may be unavailable in tests.
    }
  }

  void _applyWalletToState(CustomerWallet wallet) {
    state = state.copyWith(
      walletBalance: wallet.balanceRupees,
      transactions: wallet.transactions,
    );
  }

  Future<void> _persistWallet(String userId, CustomerWallet wallet) async {
    try {
      await ref.read(walletLocalStoreProvider).save(userId, wallet);
    } catch (_) {
      // Tests without SharedPreferences keep an in-memory wallet only.
    }
  }

  Future<void> _clearWalletCache() async {
    try {
      await ref.read(walletLocalStoreProvider).clear();
    } catch (_) {
      // Ignore cache cleanup failures during logout.
    }
  }

  CachedProfilePhoto? _readCachedProfilePhoto() {
    try {
      return ref.read(profilePhotoLocalStoreProvider).loadForActiveSession();
    } catch (_) {
      return null;
    }
  }

  Future<void> _prepareProfilePhotoSession(String userId) async {
    if (userId.isEmpty) return;
    try {
      await ref.read(profilePhotoLocalStoreProvider).prepareSessionUser(userId);
    } catch (_) {}
  }

  Future<void> _syncProfilePhotoCache(
    String userId,
    String? profileImageUrl,
  ) async {
    await _persistProfilePhoto(userId, profileImageUrl);
  }

  Future<void> _persistProfilePhoto(
    String userId,
    String? profileImageUrl, {
    List<int>? imageBytes,
  }) async {
    if (userId.isEmpty) return;
    final store = ref.read(profilePhotoLocalStoreProvider);
    if (imageBytes != null && imageBytes.isNotEmpty) {
      try {
        await store.save(
          userId: userId,
          profileImageUrl: profileImageUrl,
          imageBytes: imageBytes,
        );
      } catch (_) {}
      return;
    }

    final remote = profileImageUrl?.trim();
    if (remote == null || remote.isEmpty) {
      try {
        await store.save(userId: userId, profileImageUrl: null);
      } catch (_) {}
      return;
    }

    final cached = store.loadForActiveSession();
    if (cached?.profileImageUrl == remote && cached!.hasLocalFile) {
      try {
        await store.save(
          userId: userId,
          profileImageUrl: remote,
          localFilePath: cached.localFilePath,
        );
      } catch (_) {}
      return;
    }

    try {
      final client = ref.read(apiClientProvider);
      final resolved = ApiUrlResolver.resolve(remote) ?? remote;
      final bytes = await client.getBytes(resolved);
      await store.save(
        userId: userId,
        profileImageUrl: remote,
        imageBytes: bytes,
      );
    } catch (_) {
      try {
        await store.save(userId: userId, profileImageUrl: remote);
      } catch (_) {}
    }
  }

  Future<void> _clearProfilePhotoCache() async {
    try {
      await ref.read(profilePhotoLocalStoreProvider).clear();
    } catch (_) {}
  }

  Future<void> deleteAccount() async {
    if (!AppConfig.useApi) {
      reset();
      return;
    }
    await _repository.deleteAccount();
    reset();
  }

  void reset() {
    if (AppConfig.useApi) {
      unawaited(_clearWalletCache());
      unawaited(_clearProfilePhotoCache());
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

  SavedAddress? _findDuplicateAddress(SavedAddress candidate) {
    for (final address in state.addresses) {
      if (address.isDuplicateOf(candidate)) {
        return address;
      }
    }
    return null;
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
