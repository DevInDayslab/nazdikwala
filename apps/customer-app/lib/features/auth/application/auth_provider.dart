import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/auth_repository_impl.dart';
import '../domain/auth_session.dart';
import '../repository/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(apiClientProvider),
    ref.watch(tokenStorageProvider),
  );
});

Future<void> requestLoginOtp(WidgetRef ref, String phone) async {
  if (!AppConfig.useApi) return;
  await ref.read(authRepositoryProvider).requestOtp(phone);
}

Future<AuthSession?> verifyLoginOtp(
  WidgetRef ref, {
  required String phone,
  required String otp,
  String? name,
}) async {
  if (!AppConfig.useApi) return null;
  return ref.read(authRepositoryProvider).verifyOtp(
    phone: phone,
    otp: otp,
    name: name,
  );
}
