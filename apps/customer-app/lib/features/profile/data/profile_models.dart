import 'package:flutter/material.dart';

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.houseNumber,
    required this.street,
    required this.city,
    required this.pincode,
    this.isDefault = false,
  });

  final String id;
  final String label;
  final String houseNumber;
  final String street;
  final String city;
  final String pincode;
  final bool isDefault;

  String get fullLine {
    final parts = [
      if (houseNumber.isNotEmpty) houseNumber,
      street,
      '$city - $pincode',
    ];
    return parts.join(', ');
  }

  SavedAddress copyWith({
    String? id,
    String? label,
    String? houseNumber,
    String? street,
    String? city,
    String? pincode,
    bool? isDefault,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      houseNumber: houseNumber ?? this.houseNumber,
      street: street ?? this.street,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

class WishlistItem {
  const WishlistItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.storeName,
    required this.price,
    required this.imageColor,
    required this.placeholderIcon,
    this.imageUrl,
  });

  final String id;
  final String productId;
  final String name;
  final String storeName;
  final int price;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
  });

  final String id;
  final String title;
  final DateTime date;
  final int amount;
}

class FaqItem {
  const FaqItem({
    required this.question,
    required this.answer,
  });

  final String question;
  final String answer;
}

class ProfilePreferences {
  const ProfilePreferences({
    this.orderUpdates = true,
    this.offersAndDeals = true,
    this.smsAlerts = false,
  });

  final bool orderUpdates;
  final bool offersAndDeals;
  final bool smsAlerts;

  ProfilePreferences copyWith({
    bool? orderUpdates,
    bool? offersAndDeals,
    bool? smsAlerts,
  }) {
    return ProfilePreferences(
      orderUpdates: orderUpdates ?? this.orderUpdates,
      offersAndDeals: offersAndDeals ?? this.offersAndDeals,
      smsAlerts: smsAlerts ?? this.smsAlerts,
    );
  }
}

class ProfileState {
  const ProfileState({
    this.email = 'rahul.sharma@email.com',
    this.isPremium = false,
    this.preferences = const ProfilePreferences(),
    this.addresses = const [],
    this.wishlist = const [],
    this.walletBalance = 0,
    this.transactions = const [],
  });

  final String email;
  final bool isPremium;
  final ProfilePreferences preferences;
  final List<SavedAddress> addresses;
  final List<WishlistItem> wishlist;
  final int walletBalance;
  final List<WalletTransaction> transactions;

  ProfileState copyWith({
    String? email,
    bool? isPremium,
    ProfilePreferences? preferences,
    List<SavedAddress>? addresses,
    List<WishlistItem>? wishlist,
    int? walletBalance,
    List<WalletTransaction>? transactions,
  }) {
    return ProfileState(
      email: email ?? this.email,
      isPremium: isPremium ?? this.isPremium,
      preferences: preferences ?? this.preferences,
      addresses: addresses ?? this.addresses,
      wishlist: wishlist ?? this.wishlist,
      walletBalance: walletBalance ?? this.walletBalance,
      transactions: transactions ?? this.transactions,
    );
  }
}
