abstract final class AppRoutes {
  static const splash = '/';
  static const accountDisabled = '/account-disabled';
  static const welcome = '/welcome';
  static const otp = '/otp';
  static const name = '/onboarding/name';
  static const location = '/onboarding/location';
  static const locationDenied = '/onboarding/location-denied';
  static const address = '/onboarding/address';
  static const notifications = '/onboarding/notifications';
  static const home = '/home';
  static const brands = '/brands';
  static const shopsNearYou = '/home/shops';
  static String shopDetailPath(String shopId) => '/shops/$shopId';
  static String shopCataloguePath(String shopId) => '/shop-catalogue/$shopId';
  static String productDetailPath(String productId) => '/products/$productId';
  static const jobsNearYou = '/home/jobs';
  static String jobPath(String jobId) => '/home/jobs/$jobId';
  static const urbanServices = '/home/services';
  static const localEvents = '/home/events';
  static String eventDetailPath(String eventId) => '/home/events/$eventId';

  /// The same page above the tabs, for screens that are themselves above them.
  static String eventPagePath(String eventId) => '/events/$eventId';
  static const punjabiDhaba = '/home/food/punjabi-dhaba';
  static const search = '/search';
  static const searchResults = '/find';
  static String searchResultsPath(String query) =>
      Uri(path: searchResults, queryParameters: {'q': query}).toString();
  static const categories = '/categories';
  static const orders = '/profile/orders';
  static String rateOrderPath(String orderId) =>
      '/profile/orders/rate/$orderId';
  static String orderDetailPath(String orderId) =>
      '/profile/orders/detail/$orderId';
  static String trackOrderPath(String orderId) =>
      '/profile/orders/track/$orderId';
  static const cart = '/cart';
  static const ordersTab = '/orders';
  static String checkoutPath(String sellerId) => '/cart/checkout/$sellerId';
  static String checkoutConfirmationPath(String sellerId, {String? orderId}) {
    final base = '/cart/checkout/$sellerId/confirmed';
    if (orderId == null || orderId.isEmpty) return base;
    return '$base?orderId=$orderId';
  }

  static const profile = '/profile';
  static const profileEdit = '/profile/edit';
  static const profileAddresses = '/profile/addresses';
  static const profileWishlist = '/profile/wishlist';
  static const profileProductWishlist = '/profile/product-wishlist';
  static const profileInbox = '/profile/inbox';
  static const profileTickets = '/profile/tickets';

  static const postListing = '/buy-sell/post';
  static const myAds = '/buy-sell/my-ads';
  static const blockedUsers = '/buy-sell/blocked';
  static String listingPath(String idOrCode) => '/buy-sell/listing/$idOrCode';
  static String ticketDetailPath(String ticketId) =>
      '/profile/tickets/$ticketId';
  static const profileHelp = '/profile/help';
  static const profileTerms = '/profile/terms';
  static const profilePremium = '/profile/premium';
  static const profileWallet = '/profile/wallet';
  static const profileBookings = '/profile/bookings';
  static const messages = '/messages';
  static String chatPath(String conversationId) => '/messages/$conversationId';
}
