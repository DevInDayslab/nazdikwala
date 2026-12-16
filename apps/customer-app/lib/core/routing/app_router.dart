import '../../features/posts/data/explore_post.dart';
import '../../features/posts/presentation/post_screen.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_back.dart';
import 'popup_observer.dart';
import 'routes.dart';
import '../../features/cart/presentation/cart_screen.dart';
import '../../features/categories/presentation/categories_screen.dart';
import '../../features/cart/presentation/checkout_confirmation_screen.dart';
import '../../features/cart/presentation/checkout_screen.dart';
import '../../features/food/presentation/punjabi_dhaba_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/jobs_near_you_screen.dart';
import '../../features/onboarding/application/startup_routing.dart';
import '../../features/onboarding/data/onboarding_local_store.dart';
import '../../features/onboarding/domain/onboarding_state.dart';
import '../../features/onboarding/presentation/address_screen.dart';
import '../../features/onboarding/presentation/location_denied_screen.dart';
import '../../features/onboarding/presentation/location_screen.dart';
import '../../features/onboarding/presentation/name_screen.dart';
import '../../features/onboarding/presentation/notifications_screen.dart';
import '../../core/auth/account_disabled.dart';
import '../../features/marketplace/data/listing_models.dart';
import '../../features/marketplace/presentation/listing_detail_screen.dart';
import '../../features/marketplace/presentation/my_ads_screen.dart';
import '../../features/marketplace/presentation/post_listing_screen.dart';
import '../../features/onboarding/presentation/otp_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/welcome_screen.dart';
import '../../features/orders/presentation/order_detail_screen.dart';
import '../../features/orders/presentation/order_track_screen.dart';
import '../../features/orders/presentation/orders_screen.dart';
import '../../features/orders/presentation/rate_order_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/profile/presentation/premium_upgrade_screen.dart';
import '../../features/profile/presentation/profile_screens.dart';
import '../../features/profile/presentation/wallet_screen.dart';
import '../../features/home/presentation/brands_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/search/presentation/search_results_screen.dart';
import '../../features/events/presentation/events_screen.dart';
import '../../features/events/presentation/event_detail_screen.dart';
import '../../features/events/presentation/my_tickets_screen.dart';
import '../../features/events/presentation/ticket_detail_screen.dart';
import '../../features/events/data/events_repository.dart';
import '../../features/notifications/presentation/notification_inbox_screen.dart';
import '../../features/services/presentation/urban_services_screen.dart';
import '../../features/bookings/presentation/my_bookings_screen.dart';
import '../../features/shell/presentation/customer_shell.dart';
import '../../features/products/presentation/product_detail_screen.dart';
import '../../features/messages/data/messages_models.dart';
import '../../features/messages/presentation/chat_screen.dart';
import '../../features/messages/presentation/messages_screen.dart';
import '../../features/shops/presentation/shop_catalogue_screen.dart';
import '../../features/shops/presentation/shop_detail_screen.dart';
import '../../features/shops/presentation/shops_near_you_screen.dart';
import '../../features/products/data/product_models.dart';
import '../../features/products/presentation/product_code_screen.dart';
import '../../features/shops/presentation/shop_code_screen.dart';
import '../storage/token_storage.dart';
import '../utils/share_link.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

String? redirectLegacyDetailPaths(String path) {
  final product = RegExp(r'^/home/products/([^/]+)$').firstMatch(path);
  if (product != null) {
    return '/products/${product[1]}';
  }
  final catalogue = RegExp(r'^/home/shops/([^/]+)/catalogue$').firstMatch(path);
  if (catalogue != null) {
    return '/shop-catalogue/${catalogue[1]}';
  }
  final shop = RegExp(r'^/home/shops/([^/]+)$').firstMatch(path);
  if (shop != null) {
    return '/shops/${shop[1]}';
  }
  return null;
}

OnboardingState loadOnboardingStateForRedirect(SharedPreferences prefs) {
  final raw = prefs.getString(onboardingStateStorageKey);
  if (raw == null || raw.isEmpty) {
    return const OnboardingState();
  }
  try {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      return const OnboardingState();
    }
    return OnboardingState.fromJson(Map<String, dynamic>.from(decoded));
  } on FormatException {
    return const OnboardingState();
  }
}

String? redirectAppNavigation({
  required String path,
  required SharedPreferences prefs,
  TokenStorage? tokens,
}) {
  final legacy = redirectLegacyDetailPaths(path) ?? ShareLinks.route(path);
  if (legacy != null) return legacy;

  // Must use the hydrated session store. A fresh TokenStorage only sees
  // SharedPreferences, which no longer holds tokens after secure-storage save.
  final storage = tokens ?? TokenStorage(prefs);
  return redirectForAuthGuard(
    path: path,
    onboarding: loadOnboardingStateForRedirect(prefs),
    accessToken: storage.accessTokenOrNull,
  );
}

GoRouter createAppRouter({
  required SharedPreferences prefs,
  TokenStorage? tokens,
}) {
  final tokenStorage = tokens ?? TokenStorage(prefs);
  Widget wrap(Widget child) => PopOrHome(child: child);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    observers: [PopupObserver()],
    initialLocation: AppRoutes.splash,
    redirect: (context, state) => redirectAppNavigation(
      path: state.uri.path,
      prefs: prefs,
      tokens: tokenStorage,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => wrap(const SplashScreen()),
      ),
      GoRoute(
        path: AppRoutes.accountDisabled,
        builder: (context, state) => wrap(
          AccountDisabledScreen(
            message: state.extra is String ? state.extra as String : null,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => wrap(const WelcomeScreen()),
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (context, state) => wrap(const OtpScreen()),
      ),
      GoRoute(
        path: AppRoutes.name,
        builder: (context, state) => wrap(const NameScreen()),
      ),
      GoRoute(
        path: AppRoutes.location,
        builder: (context, state) => wrap(const LocationScreen()),
      ),
      GoRoute(
        path: AppRoutes.locationDenied,
        builder: (context, state) => wrap(const LocationDeniedScreen()),
      ),
      GoRoute(
        path: AppRoutes.address,
        builder: (context, state) => wrap(const AddressScreen()),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => wrap(const NotificationsScreen()),
      ),
      GoRoute(
        path: AppRoutes.brands,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(const BrandsScreen()),
      ),
      GoRoute(
        path: AppRoutes.searchResults,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(
          SearchResultsScreen(
            initialQuery: state.uri.queryParameters['q'] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.messages,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(const MessagesScreen()),
        routes: [
          GoRoute(
            path: ':conversationId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final conversationId = state.pathParameters['conversationId']!;
              final launchHint = state.extra is ShopChatLaunchHint
                  ? state.extra! as ShopChatLaunchHint
                  : null;
              return wrap(
                ChatScreen(
                  conversationId: conversationId,
                  launchHint: launchHint,
                ),
              );
            },
          ),
        ],
      ),
      GoRoute(
        path: '/events/:eventId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            EventDetailScreen(eventId: state.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/shops/:shopId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final shopId = state.pathParameters['shopId']!;
          return wrap(ShopDetailScreen(shopId: shopId));
        },
      ),
      GoRoute(
        path: '/shop-code/:code',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            wrap(ShopCodeScreen(code: state.pathParameters['code']!)),
      ),
      GoRoute(
        path: '/buy-sell/listing/:idOrCode',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(
          ListingDetailScreen(idOrCode: state.pathParameters['idOrCode']!),
        ),
      ),
      GoRoute(
        path: AppRoutes.postListing,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(
          PostListingScreen(
            editing: state.extra is Listing ? state.extra! as Listing : null,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.myAds,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(const MyAdsScreen()),
      ),
      GoRoute(
        path: AppRoutes.blockedUsers,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(const BlockedUsersScreen()),
      ),
      GoRoute(
        path: '/posts/:postId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(
          PostScreen(
            postId: state.pathParameters['postId']!,
            initial: state.extra is ExplorePost
                ? state.extra as ExplorePost
                : null,
          ),
        ),
      ),
      GoRoute(
        path: '/product-code/:code',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) =>
            wrap(ProductCodeScreen(code: state.pathParameters['code']!)),
      ),
      GoRoute(
        path: '/shop-catalogue/:shopId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final shopId = state.pathParameters['shopId']!;
          return wrap(ShopCatalogueScreen(shopId: shopId));
        },
      ),
      GoRoute(
        path: '/products/:productId',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final productId = state.pathParameters['productId']!;
          final extra = state.extra;
          return wrap(
            ProductDetailScreen(
              productId: productId,
              product: extra is ProductDetail ? extra : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cart,
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => wrap(const CartScreen()),
        routes: [
          GoRoute(
            path: 'checkout/:sellerId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final sellerId = state.pathParameters['sellerId']!;
              return wrap(CheckoutScreen(sellerId: sellerId));
            },
            routes: [
              GoRoute(
                path: 'confirmed',
                parentNavigatorKey: rootNavigatorKey,
                builder: (context, state) {
                  final sellerId = state.pathParameters['sellerId']!;
                  final orderId = state.uri.queryParameters['orderId'];
                  return wrap(
                    CheckoutConfirmationScreen(
                      sellerId: sellerId,
                      orderId: orderId,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return CustomerShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeScreen(),
                routes: [
                  GoRoute(
                    path: 'shops',
                    builder: (context, state) => ShopsNearYouScreen(
                      initialCategorySlug:
                          state.uri.queryParameters['category'],
                      initialLateNight:
                          state.uri.queryParameters['lateNight'] == 'true',
                    ),
                  ),
                  GoRoute(
                    path: 'jobs',
                    builder: (context, state) => const JobsNearYouScreen(),
                    routes: [
                      GoRoute(
                        path: ':jobId',
                        builder: (context, state) => JobDetailScreen(
                          jobId: state.pathParameters['jobId']!,
                        ),
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'services',
                    builder: (context, state) => const UrbanServicesScreen(),
                  ),
                  GoRoute(
                    path: 'events',
                    builder: (context, state) => const EventsScreen(),
                    routes: [
                      GoRoute(
                        path: ':eventId',
                        builder: (context, state) {
                          final eventId = state.pathParameters['eventId']!;
                          final extra = state.extra;
                          return EventDetailScreen(
                            eventId: eventId,
                            initial: extra is LocalEvent ? extra : null,
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'food/punjabi-dhaba',
                    builder: (context, state) => const PunjabiDhabaScreen(),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.search,
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.categories,
                builder: (context, state) => const CategoriesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.ordersTab,
                builder: (context, state) => const OrdersScreen(isTab: true),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => const ProfileScreen(),
                routes: [
                  GoRoute(
                    path: 'orders',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const OrdersScreen()),
                    routes: [
                      GoRoute(
                        path: 'track/:orderId',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final orderId = state.pathParameters['orderId']!;
                          return wrap(OrderTrackScreen(orderId: orderId));
                        },
                      ),
                      GoRoute(
                        path: 'rate/:orderId',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final orderId = state.pathParameters['orderId']!;
                          return wrap(RateOrderScreen(orderId: orderId));
                        },
                      ),
                      GoRoute(
                        path: 'detail/:orderId',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final orderId = state.pathParameters['orderId']!;
                          return wrap(OrderDetailScreen(orderId: orderId));
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'bookings',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const MyBookingsScreen()),
                  ),
                  GoRoute(
                    path: 'edit',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        wrap(const EditProfileScreen()),
                  ),
                  GoRoute(
                    path: 'addresses',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        wrap(const SavedAddressesScreen()),
                  ),
                  GoRoute(
                    path: 'wallet',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const WalletScreen()),
                  ),
                  GoRoute(
                    path: 'wishlist',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const WishlistScreen()),
                  ),
                  GoRoute(
                    path: 'product-wishlist',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        wrap(const WishlistScreen(showProducts: true)),
                  ),
                  GoRoute(
                    path: 'inbox',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        wrap(const NotificationInboxScreen()),
                  ),
                  GoRoute(
                    path: 'tickets',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const MyTicketsScreen()),
                    routes: [
                      GoRoute(
                        path: ':ticketId',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final ticketId = state.pathParameters['ticketId']!;
                          final extra = state.extra;
                          return wrap(
                            TicketDetailScreen(
                              ticketId: ticketId,
                              initial: extra is EventTicket ? extra : null,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  GoRoute(
                    path: 'help',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const HelpCenterScreen()),
                  ),
                  GoRoute(
                    path: 'terms',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) => wrap(const TermsScreen()),
                  ),
                  GoRoute(
                    path: 'premium',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) =>
                        wrap(const PremiumUpgradeScreen()),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
