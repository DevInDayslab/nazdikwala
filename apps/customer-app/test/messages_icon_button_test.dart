import 'package:customer_app/core/config/app_config.dart';
import 'package:customer_app/core/routing/routes.dart';
import 'package:customer_app/core/storage/local_preferences.dart';
import 'package:customer_app/core/theme/app_theme.dart';
import 'package:customer_app/features/home/presentation/widgets/home_header.dart';
import 'package:customer_app/features/messages/presentation/messages_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppConfig.useApiOverride = false;
  });

  tearDown(() {
    AppConfig.useApiOverride = null;
  });

  Future<void> setPhoneSize(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('home messages icon opens the messages screen', (tester) async {
    await setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(
            body: HomeTopBar(),
          ),
        ),
        GoRoute(
          path: AppRoutes.messages,
          builder: (context, state) => const MessagesScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('messages-icon-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Messages'), findsOneWidget);
    expect(router.state.uri.path, AppRoutes.messages);
  });
}
