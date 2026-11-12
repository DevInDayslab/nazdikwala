import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_connectivity_recovery.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/theme/app_colors.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/data/cart_formatters.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../shops/presentation/widgets/shop_catalogue_widgets.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../../profile/application/profile_provider.dart';
import '../application/customer_main_tab_provider.dart';

class CustomerShell extends ConsumerStatefulWidget {
  const CustomerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends ConsumerState<CustomerShell>
    with WidgetsBindingObserver {
  String? _shownReviewOrderId;
  int? _lastSyncedBranchIndex;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final profile = ref.read(onboardingProvider);
      if (profile.isAuthenticated) {
        unawaited(
          initializeCustomerPushNotifications(ref, GoRouter.of(context)),
        );
      }
    });
  }

  void _syncMainTabIndex() {
    final index = widget.navigationShell.currentIndex;
    final tab = index >= 0 && index < HomeNavItem.values.length
        ? HomeNavItem.values[index]
        : HomeNavItem.home;
    ref.read(customerMainTabIndexProvider.notifier).setTab(tab);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final notifier = ref.read(ordersProvider.notifier);
    switch (state) {
      case AppLifecycleState.resumed:
        recoverApiConnectivity(ref);
        notifier.setForegroundPolling(true);
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        notifier.setForegroundPolling(false);
    }
  }

  void _syncMainTabIndexWhenBranchChanges(int branchIndex) {
    if (_lastSyncedBranchIndex == branchIndex) {
      return;
    }
    _lastSyncedBranchIndex = branchIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncMainTabIndex();
    });
  }

  @override
  Widget build(BuildContext context) {
    final branchIndex = widget.navigationShell.currentIndex;
    _syncMainTabIndexWhenBranchChanges(branchIndex);
    final selected = branchIndex >= 0 && branchIndex < HomeNavItem.values.length
        ? HomeNavItem.values[branchIndex]
        : HomeNavItem.home;
    final cart = ref.watch(cartProvider);
    final showHomeViewCart =
        selected == HomeNavItem.home && cart.totalItemCount > 0;

    ref.listen<String?>(
      ordersProvider.select((state) => state.pendingReviewOrderId),
      (previous, next) {
        if (next == null || next == _shownReviewOrderId) {
          return;
        }
        _shownReviewOrderId = next;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          openOrderDetail(next);
        });
      },
    );

    return PopOrHome(
      child: Scaffold(
        backgroundColor: AppColors.homeBg,
        body: widget.navigationShell,
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showHomeViewCart)
              ShopCatalogueViewCartBar(
                itemCount: cart.totalItemCount,
                priceLabel: CartFormatters.inr(cart.subtotal),
                onTap: () => goToCart(context),
              ),
            HomeBottomNav(
              selected: selected,
              cartBadgeCount: cart.totalItemCount,
              onItemSelected: (item) {
                ref.read(customerMainTabIndexProvider.notifier).setTab(item);
                final maxIndex = HomeNavItem.values.length - 1;
                final index = item.index.clamp(0, maxIndex);
                widget.navigationShell.goBranch(
                  index,
                  initialLocation: index == widget.navigationShell.currentIndex,
                );
                if (item == HomeNavItem.profile) {
                  unawaited(
                    ref.read(profileProvider.notifier).refreshOrdersCount(),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
