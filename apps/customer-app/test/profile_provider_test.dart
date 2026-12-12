import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:customer_app/features/profile/data/profile_photo_local_store.dart';
import 'package:customer_app/features/profile/data/wallet_local_store.dart';
import 'package:customer_app/features/profile/data/wallet_models.dart';
import 'package:customer_app/features/profile/data/wallet_repository.dart';
import 'package:customer_app/features/profile/repository/profile_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

Future<ProviderContainer> createApiProfileContainer({
  List overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      ...overrides,
    ],
  );
}

void main() {
  test('toggleWishlist adds and removes a product', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(profileProvider.notifier);
    final product = ProductsMockData.detailFor('wireless-earbuds');
    final item = WishlistItem.fromProduct(product);

    expect(notifier.isWishlisted(product.id), isFalse);

    expect(notifier.toggleWishlist(item), isTrue);
    expect(notifier.isWishlisted(product.id), isTrue);
    expect(
      container
          .read(profileProvider)
          .wishlist
          .any((entry) => entry.productId == product.id),
      isTrue,
    );

    expect(notifier.toggleWishlist(item), isFalse);
    expect(notifier.isWishlisted(product.id), isFalse);
  });

  test('fromProduct copies sale price, shop, and discount', () {
    final product = ProductsMockData.detailFor('iphone-15');
    final item = WishlistItem.fromProduct(product);

    expect(item.productId, product.id);
    expect(item.storeName, product.seller.name);
    expect(item.shopId, product.seller.shopId);
    expect(item.salePriceLabel, product.salePrice);
    expect(item.mrpLabel, product.mrp);
    expect(item.hasDiscount, isTrue);
  });

  test('saveProfileDetails saves email, gender, and date of birth', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final container = await createApiProfileContainer(
      overrides: [
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);

    final bornOn = DateTime(1998, 4, 12);
    await container
        .read(profileProvider.notifier)
        .saveProfileDetails(
          name: 'Rahul Sharma',
          email: 'rahul.sharma@email.com',
          gender: 'Male',
          dateOfBirth: bornOn,
        );

    final profile = container.read(profileProvider);
    expect(profile.name, 'Rahul Sharma');
    expect(profile.email, 'rahul.sharma@email.com');
    expect(profile.gender, 'Male');
    expect(profile.dateOfBirth, bornOn);
  });

  test(
    'saveProfileDetails applies local name before the API returns',
    () async {
      AppConfig.useApiOverride = true;
      addTearDown(() => AppConfig.useApiOverride = null);

      final slow = _SlowSaveRepo();
      addTearDown(() {
        if (!slow.gate.isCompleted) slow.gate.complete();
      });
      final container = await createApiProfileContainer(
        overrides: [profileRepositoryProvider.overrideWithValue(slow)],
      );
      addTearDown(container.dispose);

      final pending = container
          .read(profileProvider.notifier)
          .saveProfileDetails(name: 'Asha Kumar', email: 'asha@email.com');
      expect(container.read(profileProvider).name, 'Asha Kumar');
      expect(container.read(profileProvider).email, 'asha@email.com');
      expect(slow.finished, isFalse);

      slow.gate.complete();
      await pending;
      expect(slow.finished, isTrue);
    },
  );

  test(
    'updateProfileImage uploads then stores the returned media URL',
    () async {
      AppConfig.useApiOverride = true;
      addTearDown(() => AppConfig.useApiOverride = false);

      final fake = FakeProfileRepository();
      final container = await createApiProfileContainer(
        overrides: [profileRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      await container.read(profileProvider.notifier).updateProfileImage(const [
        0xff,
        0xd8,
        0xff,
        0xd9,
      ]);

      expect(fake.lastUploadedBytes, const [0xff, 0xd8, 0xff, 0xd9]);
      expect(
        container.read(profileProvider).profileImageUrl,
        '/v1/media/fake-avatar/content',
      );
    },
  );

  test('name then profile photo both persist on the user', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final fake = FakeProfileRepository();
    final container = await createApiProfileContainer(
      overrides: [profileRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).updateName('Asha Verma');
    await container.read(profileProvider.notifier).updateProfileImage(const [
      0xff,
      0xd8,
      0xff,
      0xd9,
    ]);

    final profile = container.read(profileProvider);
    expect(profile.name, 'Asha Verma');
    expect(profile.profileImageUrl, '/v1/media/fake-avatar/content');
    expect(fake.lastUploadedBytes, const [0xff, 0xd8, 0xff, 0xd9]);
  });

  test('customer wallet JSON uses paise and credit signs', () {
    final wallet = CustomerWallet.fromJson({
      'balanceMinor': 10000,
      'transactions': [
        {
          'id': 't1',
          'type': 'CREDIT',
          'amountMinor': 10000,
          'description': 'Wallet top-up',
          'createdAt': '2026-09-04T00:00:00.000Z',
        },
      ],
    });
    expect(wallet.balanceRupees, 100);
    expect(wallet.transactions.single.amount, 100);
  });

  test('subscription JSON hydrates premium plan and expiry', () {
    final status = PremiumSubscriptionStatus.fromJson({
      'isPremium': true,
      'subscription': {
        'status': 'ACTIVE',
        'provider': 'RAZORPAY',
        'startsAt': '2026-09-19T00:00:00.000Z',
        'expiresAt': '2026-10-04T00:00:00.000Z',
        'plan': {'name': 'Gloxal Premium'},
      },
    });
    expect(status.isPremium, isTrue);
    expect(status.planName, 'Gloxal Premium');
    expect(status.status, 'ACTIVE');
    expect(status.provider, 'RAZORPAY');
    expect(status.isWallet, isFalse);
    expect(status.startsAt, DateTime.parse('2026-09-19T00:00:00.000Z'));
    expect(status.expiresAt, DateTime.parse('2026-10-04T00:00:00.000Z'));
    expect(status.priceMinor, 9900);
  });

  test('refreshSubscription loads GET /v1/me/subscription', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final wallet = _FakeWalletRepository(
      subscription: PremiumSubscriptionStatus(
        isPremium: true,
        planName: 'Gloxal Premium',
        status: 'ACTIVE',
        expiresAt: DateTime(2026, 10, 4),
      ),
    );
    final container = ProviderContainer(
      overrides: [walletRepositoryProvider.overrideWithValue(wallet)],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).refreshSubscription();

    expect(wallet.getCalls, 1);
    final profile = container.read(profileProvider);
    expect(profile.isPremium, isTrue);
    expect(profile.premiumPlanName, 'Gloxal Premium');
  });

  test('UserProfile.fromJson reads stored ordersCount', () {
    final profile = UserProfile.fromJson({
      'id': 'user-1',
      'phone': '+919876543210',
      'ordersCount': 4,
    });
    expect(profile.ordersCount, 4);
  });

  test('recordPlacedOrder increments the profile order count', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final before = container.read(profileProvider).ordersCount;
    container.read(profileProvider.notifier).recordPlacedOrder();
    expect(container.read(profileProvider).ordersCount, before + 1);
  });

  test('refreshOrdersCount uses GET /v1/me ordersCount', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository(
            user: const UserProfile(
              id: 'user-1',
              phone: '+919876543210',
              ordersCount: 4,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).refreshOrdersCount();
    expect(container.read(profileProvider).ordersCount, 4);
  });

  test('cancelPremiumSubscription refreshes status afterwards', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final wallet = _FakeWalletRepository(
      subscription: const PremiumSubscriptionStatus(isPremium: true),
    );
    final container = ProviderContainer(
      overrides: [
        walletRepositoryProvider.overrideWithValue(wallet),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).cancelPremiumSubscription();
    expect(wallet.cancelCalls, 1);
    expect(wallet.getCalls, greaterThan(0));
    expect(container.read(profileProvider).isPremium, isFalse);
  });

  test(
    'confirmPremiumCheckout verifies Razorpay then refreshes status',
    () async {
      AppConfig.useApiOverride = true;
      addTearDown(() => AppConfig.useApiOverride = false);

      final wallet = _FakeWalletRepository(
        subscription: const PremiumSubscriptionStatus(isPremium: false),
      );
      final container = ProviderContainer(
        overrides: [
          walletRepositoryProvider.overrideWithValue(wallet),
          profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(profileProvider.notifier)
          .confirmPremiumCheckout(
            razorpaySubscriptionId: 'sub_test',
            razorpayPaymentId: 'pay_test',
            razorpaySignature: 'sig',
          );
      expect(wallet.verifyCalls, 1);
      expect(container.read(profileProvider).isPremium, isTrue);
    },
  );

  test('build hydrates profile photo URL from local cache', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    const userId = 'user-photo-cache';
    await ProfilePhotoLocalStore(
      prefs,
    ).save(userId: userId, profileImageUrl: '/media/users/avatar.jpg');

    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);

    expect(
      container.read(profileProvider).profileImageUrl,
      '/media/users/avatar.jpg',
    );
  });

  test(
    'build hydrates wallet from local cache for active session user',
    () async {
      AppConfig.useApiOverride = true;
      addTearDown(() => AppConfig.useApiOverride = false);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      const userId = 'user-wallet-cache';
      final txnDate = DateTime(2025, 6, 1);
      await WalletLocalStore(prefs).save(
        userId,
        CustomerWallet(
          balanceMinor: 12500,
          transactions: [
            WalletTransaction(
              id: 'txn-1',
              title: 'Top-up',
              date: txnDate,
              amount: 125,
            ),
          ],
        ),
      );

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      expect(container.read(profileProvider).walletBalance, 125);
      expect(container.read(profileProvider).transactions, hasLength(1));
    },
  );

  test('payPremiumWithWallet activates premium and refreshes wallet', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final wallet = _FakeWalletRepository(
      subscription: const PremiumSubscriptionStatus(isPremium: false),
    );
    final container = ProviderContainer(
      overrides: [
        walletRepositoryProvider.overrideWithValue(wallet),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).payPremiumWithWallet();
    expect(wallet.walletPayCalls, 1);
    expect(container.read(profileProvider).isPremium, isTrue);
    expect(container.read(profileProvider).premiumPriceMinor, 9900);
  });
}

class _FakeWalletRepository extends WalletRepository {
  _FakeWalletRepository({required this.subscription})
    : super(_UnusedApiClient());

  PremiumSubscriptionStatus subscription;
  var getCalls = 0;
  var cancelCalls = 0;
  var verifyCalls = 0;
  var walletPayCalls = 0;

  @override
  Future<CustomerWallet> getWallet() async {
    return const CustomerWallet(balanceMinor: 0);
  }

  @override
  Future<PremiumSubscriptionStatus> getSubscription() async {
    getCalls++;
    return subscription;
  }

  @override
  Future<PremiumSubscriptionStatus> verifyPremium({
    required String razorpaySubscriptionId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    verifyCalls++;
    subscription = const PremiumSubscriptionStatus(
      isPremium: true,
      planName: 'Gloxal Premium',
      status: 'ACTIVE',
    );
    return subscription;
  }

  @override
  Future<void> cancelPremium() async {
    cancelCalls++;
    subscription = const PremiumSubscriptionStatus(isPremium: false);
  }

  @override
  Future<PremiumSubscriptionStatus> payPremiumWithWallet() async {
    walletPayCalls++;
    subscription = const PremiumSubscriptionStatus(
      isPremium: true,
      planName: 'Gloxal Premium',
      status: 'ACTIVE',
      priceMinor: 9900,
    );
    return subscription;
  }
}

class _UnusedApiClient extends ApiClient {
  _UnusedApiClient() : super(TokenStorage(_ThrowingPrefs()));
}

class _ThrowingPrefs implements SharedPreferences {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SlowSaveRepo extends FakeProfileRepository {
  var finished = false;
  final gate = Completer<void>();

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
    await gate.future;
    finished = true;
    return super.updateProfile(
      name: name,
      email: email,
      gender: gender,
      dateOfBirth: dateOfBirth,
      profileImageUrl: profileImageUrl,
      orderUpdatesEnabled: orderUpdatesEnabled,
      offersEnabled: offersEnabled,
      smsAlertsEnabled: smsAlertsEnabled,
    );
  }
}
