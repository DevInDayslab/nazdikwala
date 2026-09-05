import '../../products/data/products_mock_data.dart';
import 'profile_models.dart';

abstract final class ProfileMockData {
  static const initialAddresses = [
    SavedAddress(
      id: 'addr-home',
      label: 'Home',
      houseNumber: '42',
      street: 'MP Nagar Zone 2',
      city: 'Bhopal',
      pincode: '462011',
      isDefault: true,
      latitude: 23.2599,
      longitude: 77.4126,
    ),
    SavedAddress(
      id: 'addr-work',
      label: 'Work',
      houseNumber: 'Office 3B',
      street: 'Arera Colony',
      city: 'Bhopal',
      pincode: '462016',
      latitude: 23.2156,
      longitude: 77.4305,
    ),
  ];

  static final wishlist = [
    WishlistItem.fromProduct(ProductsMockData.detailFor('iphone-15')),
    WishlistItem.fromProduct(ProductsMockData.detailFor('running-shoes')),
    WishlistItem.fromProduct(ProductsMockData.detailFor('bluetooth-speaker')),
    WishlistItem.fromProduct(ProductsMockData.detailFor('samsung-tv-43')),
  ];

  static final transactions = [
    WalletTransaction(
      id: 'txn-1',
      title: 'Welcome bonus',
      date: DateTime(2026, 8, 1),
      amount: 200,
    ),
    WalletTransaction(
      id: 'txn-2',
      title: 'Ad campaign - Shiv Electronics',
      date: DateTime(2026, 8, 10),
      amount: -50,
    ),
    WalletTransaction(
      id: 'txn-3',
      title: 'Wallet top-up',
      date: DateTime(2026, 8, 15),
      amount: 500,
    ),
  ];

  static const faqs = [
    FaqItem(
      question: 'How do I track my order?',
      answer:
          'Go to Profile > My Orders, tap Track order on any active delivery, and follow the live status updates.',
    ),
    FaqItem(
      question: 'Can I change my delivery address?',
      answer:
          'Yes. Open Profile > Saved Addresses to add, edit, or set a default address before checkout.',
    ),
    FaqItem(
      question: 'How does Nazdikwala Premium work?',
      answer:
          'Premium unlocks city-wide search, unlimited results, and price history across sellers.',
    ),
    FaqItem(
      question: 'How do I contact a seller?',
      answer:
          'Open the shop page or an active order and use the chat option to message the seller directly.',
    ),
  ];

  static const termsText = '''
Last updated: August 2026

1. Acceptance of Terms
By using Nazdikwala, you agree to these terms and our privacy practices.

2. Marketplace Services
Nazdikwala connects buyers with local sellers. Product availability, pricing, and delivery timelines are set by sellers unless stated otherwise.

3. Orders and Payments
All payments are processed securely. Order totals, taxes, and fees are confirmed at checkout. Refunds follow seller and platform policies.

4. User Responsibilities
You agree to provide accurate account information, use the app lawfully, and not misuse seller or buyer communication features.

5. Premium Services
Premium features may change over time. Subscription benefits are described in-app at the time of purchase.

6. Limitation of Liability
Nazdikwala is not liable for indirect damages arising from seller delays, product quality issues, or third-party service interruptions beyond reasonable control.

7. Contact
For support, use Help Center in the app or email support@nazdikwala.com.
''';
}
