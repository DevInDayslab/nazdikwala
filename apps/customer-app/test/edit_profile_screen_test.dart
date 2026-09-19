import 'dart:async';
import 'dart:convert';

import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/onboarding/data/onboarding_local_store.dart';
import 'package:customer_app/features/onboarding/domain/onboarding_state.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/profile/presentation/edit_profile_screen.dart';
import 'package:customer_app/features/profile/presentation/widgets/edit_profile_widgets.dart';
import 'package:customer_app/features/profile/repository/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_profile_repository.dart';

void main() {
  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  test('longDate formats month day, year', () {
    expect(ProfileDateFormat.longDate(DateTime(2000, 1, 1)), 'January 1, 2000');
  });

  testWidgets('edit profile shows existing account fields and actions', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = false;
    addTearDown(() => AppConfig.useApiOverride = null);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final fakeRepository = FakeProfileRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          profileRepositoryProvider.overrideWithValue(fakeRepository),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const EditProfileScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Date of Birth'), findsOneWidget);
    expect(find.text('Gender'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('Rahul Sharma'), findsOneWidget);
    expect(find.text('rahul.sharma@email.com'), findsOneWidget);
    expect(find.text('CHANGE AVATAR'), findsOneWidget);

    await tester.dragUntilVisible(
      find.text('Save Changes'),
      find.byType(ListView),
      const Offset(0, -400),
    );
    expect(find.text('Bhopal'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);
    expect(find.text('Discard Changes'), findsOneWidget);
  });

  testWidgets('edit profile paints from cache while profile API loads', (
    tester,
  ) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    SharedPreferences.setMockInitialValues({
      onboardingStateStorageKey: jsonEncode(
        const OnboardingState(fullName: 'Asha Kumar').toJson(),
      ),
    });
    final prefs = await SharedPreferences.getInstance();
    final slow = _SlowProfileRepo();
    addTearDown(() {
      if (!slow.getMeGate.isCompleted) slow.getMeGate.complete();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          profileRepositoryProvider.overrideWithValue(slow),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const EditProfileScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Full Name'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(slow.getMeStarted, isTrue);
    expect(slow.getMeFinished, isFalse);
  });

  testWidgets('edit profile save pops before the API finishes', (tester) async {
    await setPhoneSize(tester);
    AppConfig.useApiOverride = true;
    addTearDown(() => AppConfig.useApiOverride = null);

    SharedPreferences.setMockInitialValues({
      onboardingStateStorageKey: jsonEncode(
        const OnboardingState(fullName: 'Asha Kumar').toJson(),
      ),
    });
    final prefs = await SharedPreferences.getInstance();
    final slow = _SlowProfileRepo();
    addTearDown(() {
      if (!slow.updateGate.isCompleted) slow.updateGate.complete();
      if (!slow.getMeGate.isCompleted) slow.getMeGate.complete();
    });

    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        GoRoute(
          path: AppRoutes.profile,
          builder: (_, _) => const Text('profile-home'),
          routes: [
            GoRoute(
              path: 'edit',
              builder: (_, _) => const EditProfileScreen(),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          profileRepositoryProvider.overrideWithValue(slow),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();
    router.push(AppRoutes.profileEdit);
    await tester.pump();
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'Asha Kumar');
    await tester.dragUntilVisible(
      find.widgetWithText(FilledButton, 'Save Changes'),
      find.byType(ListView),
      const Offset(0, -400),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Save Changes'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Edit Profile'), findsNothing);
    expect(find.text('profile-home'), findsOneWidget);
    expect(slow.updateStarted, isTrue);
    expect(slow.updateFinished, isFalse);
  });
}

class _SlowProfileRepo extends FakeProfileRepository {
  var getMeStarted = false;
  var getMeFinished = false;
  var updateStarted = false;
  var updateFinished = false;
  final getMeGate = Completer<void>();
  final updateGate = Completer<void>();

  @override
  Future<UserProfile> getMe() async {
    getMeStarted = true;
    await getMeGate.future;
    getMeFinished = true;
    return super.getMe();
  }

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
    await updateGate.future;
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
