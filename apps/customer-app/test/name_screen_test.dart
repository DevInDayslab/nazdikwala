import 'dart:async';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/location/location_provider.dart';
import 'package:customer_app/core/location/location_service.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/features/onboarding/presentation/name_screen.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/repository/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

void main() {
  testWidgets('name continue saves profile name before advancing', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final slow = _SlowNameRepo();
    addTearDown(() {
      if (!slow.gate.isCompleted) slow.gate.complete();
    });

    final router = GoRouter(
      initialLocation: AppRoutes.name,
      routes: [
        GoRoute(
          path: AppRoutes.name,
          builder: (_, _) => const NameScreen(),
        ),
        GoRoute(
          path: AppRoutes.location,
          builder: (_, _) => const Text('location-next'),
        ),
        GoRoute(
          path: AppRoutes.notifications,
          builder: (_, _) => const Text('notifications-next'),
        ),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Text('home-next'),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          profileRepositoryProvider.overrideWithValue(slow),
          locationServiceProvider.overrideWithValue(
            LocationService(
              checkPermission: () async => PermissionStatus.denied,
              requestPermission: () async => PermissionStatus.denied,
              lastKnownPosition: () async => null,
              currentPosition: (_) async {
                throw Exception('no gps');
              },
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Asha Kumar');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(slow.updateStarted, isTrue);
    expect(slow.updateFinished, isFalse);
    expect(find.text('What should we call you?'), findsOneWidget);

    slow.gate.complete();
    await tester.pump();
    await tester.pump();

    expect(slow.updateFinished, isTrue);
    expect(slow.savedName, 'Asha Kumar');
  });
}

class _SlowNameRepo extends FakeProfileRepository {
  var updateStarted = false;
  var updateFinished = false;
  String? savedName;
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
    updateStarted = true;
    savedName = name;
    await gate.future;
    updateFinished = true;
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
