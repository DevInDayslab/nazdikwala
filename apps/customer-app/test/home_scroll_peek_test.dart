import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:customer_app/features/home/application/home_scroll_peek_provider.dart';

void main() {
  test('cart peek stays hidden at top and reveals on downward scroll', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(homeScrollCartPeekProvider.notifier);
    expect(container.read(homeScrollCartPeekProvider), isFalse);

    notifier.onScroll(40);
    expect(container.read(homeScrollCartPeekProvider), isTrue);

    notifier.onScroll(45);
    expect(container.read(homeScrollCartPeekProvider), isTrue);

    notifier.onScroll(38);
    expect(container.read(homeScrollCartPeekProvider), isFalse);

    notifier.onScroll(8);
    expect(container.read(homeScrollCartPeekProvider), isFalse);
  });
}
