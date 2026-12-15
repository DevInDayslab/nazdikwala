import '../../../core/network/api_client.dart';
import 'wallet_models.dart';

class WalletRepository {
  WalletRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CustomerWallet> getWallet() async {
    final body = await _apiClient.getJson('/v1/me/wallet');
    return CustomerWallet.fromJson(body);
  }

  Future<WalletTopUpSession> createTopUp(int amountMinor) async {
    final idemKey =
        'wallet-topup-$amountMinor-${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
    final body = await _apiClient.postJson(
      '/v1/me/wallet/top-ups',
      headers: {'Idempotency-Key': idemKey},
      body: {'amountMinor': amountMinor},
    );
    return WalletTopUpSession.fromJson(body);
  }

  Future<CustomerWallet> verifyTopUp({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/me/wallet/top-ups/verify',
      headers: {'Idempotency-Key': 'verify-$razorpayOrderId'},
      body: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return CustomerWallet.fromJson(body);
  }

  Future<PremiumCheckoutSession> startPremium() async {
    final body = await _apiClient.postJson('/v1/me/subscriptions');
    return PremiumCheckoutSession.fromJson(body);
  }

  Future<PremiumSubscriptionStatus> verifyPremium({
    required String razorpaySubscriptionId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/me/subscriptions/verify',
      headers: {'Idempotency-Key': 'verify-$razorpaySubscriptionId'},
      body: {
        'razorpaySubscriptionId': razorpaySubscriptionId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return PremiumSubscriptionStatus.fromJson(body);
  }

  /// iOS: the server asks Apple about [transactionId] and activates Premium.
  Future<PremiumSubscriptionStatus> verifyApplePremium(
    String transactionId,
  ) async {
    final body = await _apiClient.postJson(
      '/v1/me/subscriptions/apple/verify',
      body: {'transactionId': transactionId},
    );
    return PremiumSubscriptionStatus.fromJson(body);
  }

  Future<void> cancelPremium() async {
    await _apiClient.postJson('/v1/me/subscriptions/cancel');
  }

  Future<PremiumSubscriptionStatus> payPremiumWithWallet() async {
    final idemKey =
        'premium-wallet-${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
    final body = await _apiClient.postJson(
      '/v1/me/subscriptions/pay-with-wallet',
      headers: {'Idempotency-Key': idemKey},
    );
    return PremiumSubscriptionStatus.fromJson(body);
  }

  Future<PremiumSubscriptionStatus> getSubscription() async {
    final body = await _apiClient.getJson('/v1/me/subscription');
    return PremiumSubscriptionStatus.fromJson(body);
  }
}
