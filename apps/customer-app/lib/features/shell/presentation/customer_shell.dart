import '../../posts/data/explore_post.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_connectivity_recovery.dart';
import '../../../core/routing/app_back.dart';
import '../../../core/routing/popup_observer.dart';
import '../../../core/routing/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../cart/application/cart_provider.dart';
import '../../cart/data/cart_formatters.dart';
import '../../cart/presentation/cart_navigation.dart';
import '../../home/application/home_active_order_peek.dart';
import '../../home/application/home_active_order_peek_dismiss_provider.dart';
import '../../home/presentation/widgets/home_active_order_peek_bar.dart';
import '../../home/presentation/widgets/home_bottom_nav.dart';
import '../../cart/presentation/floating_cart_pill.dart';
import '../../notifications/application/push_notifications_provider.dart';
import '../../onboarding/application/onboarding_provider.dart';
import '../../messages/application/messages_provider.dart';
import '../../orders/application/orders_provider.dart';
import '../../orders/presentation/order_detail_navigation.dart';
import '../../orders/presentation/widgets/rate_order_widgets.dart';
import '../../profile/application/profile_provider.dart';
import '../application/customer_main_tab_provider.dart';
import '../../profile/presentation/require_address.dart';

class CustomerShell extends ConsumerStatefulWidget {
  const CustomerShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<CustomerShell> createState() => _CustomerShellState();
}

/// Root path of each tab; anything else is a page pushed on top of a tab.
const _tabRoots = {
  AppRoutes.home,
  AppRoutes.search,
  AppRoutes.categories,
  AppRoutes.ordersTab,
  AppRoutes.profile,
};

class _CustomerShellState extends ConsumerState<CustomerShell>
    with WidgetsBindingObserver {
  String? _shownReviewOrderId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) requireSavedAddress(context, ref);
    });
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncMainTabIndex();
      final profile = ref.read(onboardingProvider);
      if (profile.isAuthenticated) {
        unawaited(
          initializeCustomerPushNotifications(ref, GoRouter.of(context)),
        );
        unawaited(ref.read(messagesProvider.notifier).ensureGlobalInboxSync());
        ref.read(messagesProvider.notifier).setForegroundSync(true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant CustomerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.navigationShell.currentIndex !=
        widget.navigationShell.currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncMainTabIndex();
      });
    }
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
    final ordersNotifier = ref.read(ordersProvider.notifier);
    final messagesNotifier = ref.read(messagesProvider.notifier);
    switch (state) {
      case AppLifecycleState.resumed:
        recoverApiConnectivity(ref);
        ordersNotifier.setForegroundPolling(true);
        messagesNotifier.setForegroundSync(true);
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        ordersNotifier.setForegroundPolling(false);
        messagesNotifier.setForegroundSync(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final branchIndex = widget.navigationShell.currentIndex;
    final selected = branchIndex >= 0 && branchIndex < HomeNavItem.values.length
        ? HomeNavItem.values[branchIndex]
        : HomeNavItem.home;
    final cart = ref.watch(cartProvider);
    final dismissedOrderPeekId = ref.watch(
      homeActiveOrderPeekDismissedProvider,
    );
    final activeOrder = primaryHomeActiveOrder(
      ref.watch(ordersProvider).activeOrders,
    );
    final showActiveOrderPeek = isHomeActiveOrderPeekVisible(
      activeOrder,
      dismissedOrderPeekId,
    );
    ref.listen<String?>(
      ordersProvider.select((state) => state.pendingReviewOrderId),
      (previous, next) {
        if (next == null || next == _shownReviewOrderId) {
          return;
        }
        _shownReviewOrderId = next;
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final ordersState = ref.read(ordersProvider);
          final active = ordersState.activeOrders
              .where((order) => order.id == next)
              .firstOrNull;
          final storeName = active?.sellerName ?? 'this store';
          await showRateOrderSheet(
            context,
            orderId: next,
            storeName: storeName,
          );
          if (!mounted) return;
          if (!ref.read(ordersProvider).isReviewed(next)) {
            ref.read(ordersProvider.notifier).clearPendingReview();
          }
        });
      },
    );

    final router = GoRouter.of(context);

    return PopOrHome(
      child: Scaffold(
        backgroundColor: AppColors.homeBg,
        // Content scrolls under the frosted bottom bar.
        extendBody: true,
        body: widget.navigationShell,
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Rebuild on every route change (the shell itself doesn't when
            // a page is pushed inside a tab) so the bar knows about it.
            ListenableBuilder(
              listenable: router.routerDelegate,
              builder: (context, _) {
                final top = router.routerDelegate.currentConfiguration.last;
                final lateNightOpen =
                    top is ImperativeRouteMatch &&
                    top.matches.uri.path == AppRoutes.shopsNearYou &&
                    top.matches.uri.queryParameters['lateNight'] == 'true';
                final onSubPage = !_tabRoots.contains(
                  // `uri` stays on the tab root after a push; the top match
                  // is the page actually showing.
                  top.matchedLocation,
                );
                // Cart has no tab, so its bar follows the shopper to every tab.
                final showCart = !onSubPage;
                final nav = HomeBottomNav(
                  selected: selected,
                  lateNightOpen: lateNightOpen,
                  onSubPage: onSubPage,
                  // Already on Late Night: tapping again does nothing.
                  onLateNightTap: lateNightOpen
                      ? () {}
                      : () => context.push(
                          '${AppRoutes.shopsNearYou}?lateNight=true',
                        ),
                  onItemSelected: (item) {
                    ref
                        .read(customerMainTabIndexProvider.notifier)
                        .setTab(item);
                    final maxIndex = HomeNavItem.values.length - 1;
                    final index = item.index.clamp(0, maxIndex);
                    // Tapping Explore again, on Explore, goes back to the top.
                    if (item == HomeNavItem.search &&
                        index == widget.navigationShell.currentIndex) {
                      ref.read(exploreScrollToTopProvider.notifier).request();
                    }
                    widget.navigationShell.goBranch(
                      index,
                      initialLocation:
                          index == widget.navigationShell.currentIndex,
                    );
                    if (item == HomeNavItem.profile) {
                      unawaited(
                        ref.read(profileProvider.notifier).refreshOrdersCount(),
                      );
                    }
                  },
                );
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Like the tab bar, the floating bars step aside for dialogs
                    // and sheets.
                    ValueListenableBuilder<int>(
                      valueListenable: openPopups,
                      builder: (context, popups, bars) => Visibility(
                        visible: popups == 0,
                        maintainState: true,
                        child: bars!,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Same slot as View cart; above it when both apply.
                          if (showCart &&
                              showActiveOrderPeek &&
                              activeOrder != null)
                            Dismissible(
                              key: ValueKey<String>(
                                'home-order-peek-${activeOrder.id}',
                              ),
                              onDismissed: (_) => ref
                                  .read(
                                    homeActiveOrderPeekDismissedProvider
                                        .notifier,
                                  )
                                  .dismiss(activeOrder.id),
                              child: HomeActiveOrderPeekBar(
                                order: activeOrder,
                                onOpen: () => openOrderDetail(activeOrder.id),
                              ),
                            ),
                          FloatingCartPill(
                            itemCount: showCart ? cart.totalItemCount : 0,
                            priceLabel: CartFormatters.inr(cart.subtotal),
                            imageUrls: [
                              for (final item in cart.items) item.imageUrl,
                            ],
                            onTap: () => goToCart(context),
                          ),
                        ],
                      ),
                    ),
                    nav,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
