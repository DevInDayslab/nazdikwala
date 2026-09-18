import 'package:customer_app/core/network/api_client.dart';
import 'package:customer_app/core/storage/token_storage.dart';
import 'package:customer_app/features/profile/data/wallet_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('getSubscription calls GET /v1/me/subscription', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = WalletRepository(client);

    final status = await repo.getSubscription();

    expect(client.path, '/v1/me/subscription');
    expect(status.isPremium, isTrue);
    expect(status.planName, 'Nazdikwala Premium');
    expect(status.priceMinor, 9900);
  });

  test('payPremiumWithWallet posts to pay-with-wallet', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = WalletRepository(client);

    final status = await repo.payPremiumWithWallet();

    expect(client.path, '/v1/me/subscriptions/pay-with-wallet');
    expect(client.headers?['Idempotency-Key'], isNotEmpty);
    expect(status.isPremium, isTrue);
    expect(status.priceMinor, 9900);
  });

  test('startPremium and verifyPremium post checkout then confirm', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final client = _RecordingApiClient(TokenStorage(prefs));
    final repo = WalletRepository(client);

    final session = await repo.startPremium();
    expect(client.path, '/v1/me/subscriptions');
    expect(session.razorpaySubscriptionId, 'sub_test');
    expect(session.keyId, 'rzp_test_key');
    expect(session.amountMinor, 9900);

    final status = await repo.verifyPremium(
      razorpaySubscriptionId: 'sub_test',
      razorpayPaymentId: 'pay_test',
      razorpaySignature: 'sig',
    );
    expect(client.path, '/v1/me/subscriptions/verify');
    expect(client.body, {
      'razorpaySubscriptionId': 'sub_test',
      'razorpayPaymentId': 'pay_test',
      'razorpaySignature': 'sig',
    });
    expect(status.isPremium, isTrue);
  });
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(super.tokenStorage);

  String? path;
  Map<String, dynamic>? body;
  Map<String, String>? headers;

  @override
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    this.path = path;
    return {
      'isPremium': true,
      'subscription': {
        'status': 'ACTIVE',
        'expiresAt': '2026-10-04T00:00:00.000Z',
        'plan': {'name': 'Nazdikwala Premium', 'priceMinor': 9900},
      },
      'plans': [
        {'name': 'Nazdikwala Premium', 'priceMinor': 9900},
      ],
    };
  }

  @override
  Future<Map<String, dynamic>> postJson(
    String path, {
    Map<String, dynamic>? body,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    this.path = path;
    this.body = body;
    this.headers = headers;
    if (path.endsWith('/pay-with-wallet') || path.endsWith('/verify')) {
      return {
        'isPremium': true,
        'subscription': {
          'status': 'ACTIVE',
          'plan': {'name': 'Nazdikwala Premium', 'priceMinor': 9900},
        },
        'plans': [
          {'name': 'Nazdikwala Premium', 'priceMinor': 9900},
        ],
      };
    }
    return {
      'subscriptionId': 'sub_local',
      'razorpaySubscriptionId': 'sub_test',
      'keyId': 'rzp_test_key',
      'amountMinor': 9900,
      'currency': 'INR',
      'alreadyActive': false,
    };
  }
}
