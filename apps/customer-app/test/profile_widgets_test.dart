import 'package:customer_app/features/profile/presentation/widgets/profile_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'profile order stats show a skeleton instead of zero while loading',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProfileQuickStats(
              ordersCount: 0,
              wishlistCount: 2,
              ordersLoading: true,
              onOrdersTap: () {},
              onWishlistTap: () {},
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('0'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('profile-orders-skeleton')), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    },
  );

  testWidgets('profile order stats show the count after loading', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProfileQuickStats(
            ordersCount: 4,
            wishlistCount: 2,
            onOrdersTap: () {},
            onWishlistTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('4'), findsOneWidget);
    expect(find.byKey(const Key('profile-orders-skeleton')), findsNothing);
  });
}
