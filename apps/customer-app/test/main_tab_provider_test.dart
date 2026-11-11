import 'package:customer_app/features/home/presentation/widgets/home_bottom_nav.dart';
import 'package:customer_app/features/profile/application/profile_provider.dart';
import 'package:customer_app/features/shell/application/customer_main_tab_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('isPremiumProvider reads profile premium flag', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(isPremiumProvider), isFalse);
  });

  test('customerMainTabIndexProvider defaults to home', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(customerMainTabIndexProvider), HomeNavItem.home);
    container.read(customerMainTabIndexProvider.notifier).setTab(
          HomeNavItem.search,
        );
    expect(container.read(customerMainTabIndexProvider), HomeNavItem.search);
  });
}
