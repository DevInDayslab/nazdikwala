import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/products/data/products_mock_data.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/data/profile_models.dart';
import 'package:customer_app/features/profile/data/wallet_models.dart';
import 'package:customer_app/features/profile/data/wallet_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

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
    final container = ProviderContainer(
      overrides: [
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
      ],
    );
    addTearDown(container.dispose);

    final bornOn = DateTime(1998, 4, 12);
    await container.read(profileProvider.notifier).saveProfileDetails(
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
        'expiresAt': '2026-10-04T00:00:00.000Z',
        'plan': {'name': 'Nazdikwala Premium'},
      },
    });
    expect(status.isPremium, isTrue);
    expect(status.planName, 'Nazdikwala Premium');
    expect(status.status, 'ACTIVE');
    expect(status.expiresAt, DateTime.parse('2026-10-04T00:00:00.000Z'));
    expect(status.priceMinor, 9900);
  });

  test('refreshSubscription loads GET /v1/me/subscription', () async {
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = false);

    final wallet = _FakeWalletRepository(
      subscription: PremiumSubscriptionStatus(
        isPremium: true,
        planName: 'Nazdikwala Premium',
        status: 'ACTIVE',
        expiresAt: DateTime(2026, 10, 4),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        walletRepositoryProvider.overrideWithValue(wallet),
      ],
    );
    addTearDown(container.dispose);

    await container.read(profileProvider.notifier).refreshSubscription();

    expect(wallet.getCalls, 1);
    final profile = container.read(profileProvider);
    expect(profile.isPremium, isTrue);
    expect(profile.premiumPlanName, 'Nazdikwala Premium');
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

  test('confirmPremiumCheckout verifies Razorpay then refreshes status', () async {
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

    await container.read(profileProvider.notifier).confirmPremiumCheckout(
          razorpaySubscriptionId: 'sub_test',
          razorpayPaymentId: 'pay_test',
          razorpaySignature: 'sig',
        );
    expect(wallet.verifyCalls, 1);
    expect(container.read(profileProvider).isPremium, isTrue);
  });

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
    return const CustomerWallet(balanceRupees: 0);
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
      planName: 'Nazdikwala Premium',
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
      planName: 'Nazdikwala Premium',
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
