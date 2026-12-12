import 'package:customer_app/features/shops/presentation/shop_navigation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('View store from a store\'s own list goes back to that store', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(
          path: '/shops/:shopId',
          builder: (context, _) => TextButton(
            onPressed: () => context.push('/list'),
            child: const Text('see all'),
          ),
        ),
        GoRoute(
          path: '/list',
          builder: (context, _) => TextButton(
            onPressed: () => openShopDetail(context, 'a'),
            child: const Text('view store'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    router.push('/shops/a');
    await tester.pumpAndSettle();
    await tester.tap(find.text('see all'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('view store'));
    await tester.pumpAndSettle();

    // One back from the store reaches home, not a second copy of it.
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
