import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
    ),
    SavedAddress(
      id: 'addr-work',
      label: 'Work',
      houseNumber: 'Office 3B',
      street: 'Arera Colony',
      city: 'Bhopal',
      pincode: '462016',
    ),
  ];

  static const wishlist = [
    WishlistItem(
      id: 'wl-1',
      productId: 'iphone-15',
      name: 'iPhone 15',
      storeName: 'Shiv Electronics',
      price: 42999,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=400&q=80',
    ),
    WishlistItem(
      id: 'wl-2',
      productId: 'running-shoes',
      name: 'Running Shoes',
      storeName: 'Fresh Mart',
      price: 285,
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
    ),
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
          'Go to Orders, tap Track order on any active delivery, and follow the live status updates.',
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
      question: 'What is the Ad Wallet?',
      answer:
          'The Ad Wallet stores credits for promoted listings and seller campaigns. Top up anytime from Profile.',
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
