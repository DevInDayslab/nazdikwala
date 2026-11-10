import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/presentation/widgets/home_bottom_nav.dart';

final customerMainTabIndexProvider =
    NotifierProvider<CustomerMainTabIndexNotifier, HomeNavItem>(
      CustomerMainTabIndexNotifier.new,
    );

class CustomerMainTabIndexNotifier extends Notifier<HomeNavItem> {
  @override
  HomeNavItem build() => HomeNavItem.home;

  void setTab(HomeNavItem tab) {
    if (state == tab) return;
    state = tab;
  }
}

bool isCustomerMainTabActive(WidgetRef ref, HomeNavItem tab) {
  return ref.watch(customerMainTabIndexProvider) == tab;
}
