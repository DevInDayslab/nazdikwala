import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendor_app/core/config/app_config.dart';
import 'package:vendor_app/core/storage/local_preferences.dart';
import 'package:vendor_app/features/auth/application/auth_provider.dart';
import 'package:vendor_app/features/auth/domain/auth_session.dart';
import 'package:vendor_app/features/auth/presentation/otp_screen.dart';
import 'package:vendor_app/features/auth/repository/auth_repository.dart';
import 'package:vendor_app/features/onboarding/data/device_location_service.dart';
import 'package:vendor_app/features/home/presentation/vendor_shell_screen.dart';
import 'package:vendor_app/features/onboarding/presentation/launch_confirmation_screen.dart';
import 'package:vendor_app/features/vendor/application/vendor_profile_provider.dart';
import 'package:vendor_app/features/vendor/data/vendor_profile_local_store.dart';
import 'package:vendor_app/features/vendor/domain/vendor_profile.dart';

class _FakeAuthRepository implements AuthRepository {
  @override
  Future<void> checkVendorPhoneAvailability(String phone) async {}

  @override
  Future<void> requestVendorOtp(String phone) async {}

  @override
  Future<AuthSession> verifyVendorOtp({
    required String phone,
    required String otp,
  }) async {
    return AuthSession(
      accessToken: 'access-token',
      refreshToken: 'refresh-token',
      userId: 'user-1',
      phone: phone,
    );
  }

  @override
  Future<AuthSession> loginWithMsg91Token({
    required String phone,
    required String accessToken,
  }) async {
    return AuthSession(
      accessToken: accessToken,
      refreshToken: 'refresh-token',
      userId: 'user-1',
      phone: phone,
    );
  }

  @override
  Future<void> logout() async {}
}

class _FakeDeviceLocationService implements DeviceLocationService {
  @override
  Future<bool> isServiceEnabled() async => true;

  @override
  Future<LocationPermissionOutcome> requestPermission() async =>
      LocationPermissionOutcome.granted;

  @override
  Future<DevicePosition> getCurrentPosition() async {
    return const DevicePosition(
      latitude: 23.2332,
      longitude: 77.4343,
      accuracyMeters: 12,
    );
  }

  @override
  Future<String> reverseGeocode({
    required double latitude,
    required double longitude,
  }) async {
    return 'MP Nagar Zone 2, Bhopal';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    AppConfig.useApi = true;
  });

  tearDown(() {
    AppConfig.useApi = false;
  });

  testWidgets('valid OTP opens shop setup', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          myVendorProvider.overrideWith((ref) async => null),
          deviceLocationServiceProvider.overrideWithValue(
            _FakeDeviceLocationService(),
          ),
        ],
        child: const MaterialApp(
          home: OtpScreen(phone: '9718895977', reqId: 'req-1'),
        ),
      ),
    );
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
      await tester.pump();
    }

    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Verify your number'), findsNothing);
    expect(find.text('Tell us about your shop'), findsOneWidget);
  });

  testWidgets('valid OTP with pending shop opens waiting screen', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          myVendorProvider.overrideWith(
            (ref) async => VendorProfile.preview(
              name: 'Pending Shop',
              isVerified: false,
            ),
          ),
          deviceLocationServiceProvider.overrideWithValue(
            _FakeDeviceLocationService(),
          ),
        ],
        child: const MaterialApp(
          home: OtpScreen(phone: '9718895977', reqId: 'req-1'),
        ),
      ),
    );
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
      await tester.pump();
    }

    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Verify your number'), findsNothing);
    expect(find.byType(LaunchConfirmationScreen), findsOneWidget);
    expect(find.text('Submitted for review'), findsOneWidget);
    expect(find.byType(VendorShellScreen), findsNothing);
  });

  testWidgets('valid OTP uses cached profile without waiting on myVendor', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      vendorProfileStorageKey: jsonEncode({
        'id': 'vendor-cached',
        'name': 'Cached Kirana',
        'isVerified': false,
        'verificationStatus': 'PENDING',
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final gate = Completer<VendorProfile?>();
    addTearDown(() {
      if (!gate.isCompleted) gate.complete(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          myVendorProvider.overrideWith((ref) => gate.future),
          deviceLocationServiceProvider.overrideWithValue(
            _FakeDeviceLocationService(),
          ),
        ],
        child: const MaterialApp(
          home: OtpScreen(phone: '9718895977', reqId: 'req-1'),
        ),
      ),
    );
    await tester.pump();

    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(6));
    for (var i = 0; i < 6; i++) {
      await tester.enterText(fields.at(i), '${i + 1}');
      await tester.pump();
    }

    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Verify your number'), findsNothing);
    expect(find.byType(LaunchConfirmationScreen), findsOneWidget);
    expect(find.textContaining('Cached Kirana'), findsWidgets);
    expect(gate.isCompleted, isFalse);
  });
}
