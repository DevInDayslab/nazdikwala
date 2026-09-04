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
  });
}

class _RecordingApiClient extends ApiClient {
  _RecordingApiClient(super.tokenStorage);

  String? path;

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
        'plan': {'name': 'Nazdikwala Premium'},
      },
      'plans': <dynamic>[],
    };
  }
}
