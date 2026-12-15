import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../products/data/product_models.dart';

class SavedAddress {
  const SavedAddress({
    required this.id,
    required this.label,
    required this.houseNumber,
    required this.street,
    required this.city,
    required this.pincode,
    this.isDefault = false,
    this.latitude,
    this.longitude,
  });

  final String id;
  final String label;
  final String houseNumber;
  final String street;
  final String city;
  final String pincode;
  final bool isDefault;
  final double? latitude;
  final double? longitude;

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
    double? latitude,
    double? longitude,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      label: label ?? this.label,
      houseNumber: houseNumber ?? this.houseNumber,
      street: street ?? this.street,
      city: city ?? this.city,
      pincode: pincode ?? this.pincode,
      isDefault: isDefault ?? this.isDefault,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    final addressLine = json['addressLine'] as String? ?? '';
    var houseNumber = '';
    var street = addressLine;
    if (addressLine.contains(',')) {
      final separatorIndex = addressLine.indexOf(',');
      houseNumber = addressLine.substring(0, separatorIndex).trim();
      street = addressLine.substring(separatorIndex + 1).trim();
    }

    return SavedAddress(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? 'Home',
      houseNumber: houseNumber,
      street: street,
      city: json['city'] as String? ?? '',
      pincode: json['postalCode'] as String? ?? '',
      isDefault: json['isDefault'] as bool? ?? false,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toApiBody() {
    final parts = [
      if (houseNumber.isNotEmpty) houseNumber,
      if (street.isNotEmpty) street,
    ];
    return {
      'label': label,
      'addressLine': parts.join(', '),
      'city': city,
      'postalCode': pincode,
      'isDefault': isDefault,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    };
  }

  static String _norm(String value) =>
      value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Same delivery location (ignores label and default flag).
  bool isDuplicateOf(SavedAddress other) {
    return _norm(houseNumber) == _norm(other.houseNumber) &&
        _norm(street) == _norm(other.street) &&
        _norm(city) == _norm(other.city) &&
        _norm(pincode) == _norm(other.pincode);
  }

  /// One entry per physical address for profile UI lists.
  static List<SavedAddress> dedupe(List<SavedAddress> addresses) {
    final kept = <SavedAddress>[];
    for (final address in addresses) {
      final index = kept.indexWhere((item) => item.isDuplicateOf(address));
      if (index >= 0) {
        if (address.isDefault && !kept[index].isDefault) {
          kept[index] = address;
        }
        continue;
      }
      kept.add(address);
    }
    return kept;
  }
}

class FavoriteShop {
  const FavoriteShop({
    required this.vendorId,
    required this.name,
    this.nazdikwalaId,
    this.locality,
    this.imageUrl,
    this.favoritedAt,
  });

  factory FavoriteShop.fromJson(Map<String, dynamic> json) {
    return FavoriteShop(
      vendorId: json['vendorId'] as String? ?? '',
      name: json['name'] as String? ?? 'Shop',
      nazdikwalaId: json['nazdikwalaId'] as String?,
      locality: json['locality'] as String?,
      imageUrl: json['imageUrl'] as String?,
      favoritedAt: json['favoritedAt'] as String?,
    );
  }

  final String vendorId;
  final String name;
  final String? nazdikwalaId;
  final String? locality;
  final String? imageUrl;
  final String? favoritedAt;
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
    this.shopId,
    this.mrp,
    this.discountPercent = 0,
    this.quantityLabel,
    this.rating,
    this.reviewCount,
    this.salePriceLabel,
    this.mrpLabel,
    this.savingsLabel,
  });

  factory WishlistItem.fromProduct(ProductDetail product) {
    return WishlistItem(
      id: 'wl-${product.id}',
      productId: product.id,
      name: product.name,
      storeName: product.seller.name,
      shopId: product.seller.shopId,
      price: _parseAmount(product.salePrice),
      mrp: _parseAmount(product.mrp),
      discountPercent: product.discountPercent,
      quantityLabel: product.quantityLabel ?? product.subtitle,
      rating: product.rating,
      reviewCount: product.reviewCount,
      salePriceLabel: product.salePrice,
      mrpLabel: product.mrp,
      savingsLabel: product.savingsLabel,
      imageColor: product.imageColor,
      placeholderIcon: product.placeholderIcon,
      imageUrl: product.imageUrl,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'storeName': storeName,
      'price': price,
      'imageColor': imageColor.toARGB32(),
      'imageUrl': imageUrl,
      'shopId': shopId,
      'mrp': mrp,
      'discountPercent': discountPercent,
      'quantityLabel': quantityLabel,
      'rating': rating,
      'reviewCount': reviewCount,
      'salePriceLabel': salePriceLabel,
      'mrpLabel': mrpLabel,
      'savingsLabel': savingsLabel,
    };
  }

  factory WishlistItem.fromJson(Map<String, dynamic> json) {
    return WishlistItem(
      id: json['id'] as String,
      productId: json['productId'] as String,
      name: json['name'] as String,
      storeName: json['storeName'] as String,
      price: json['price'] as int,
      imageColor: Color(json['imageColor'] as int),
      placeholderIcon: LucideIcons.package,
      imageUrl: json['imageUrl'] as String?,
      shopId: json['shopId'] as String?,
      mrp: json['mrp'] as int?,
      discountPercent: json['discountPercent'] as int? ?? 0,
      quantityLabel: json['quantityLabel'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      reviewCount: json['reviewCount'] as int?,
      salePriceLabel: json['salePriceLabel'] as String?,
      mrpLabel: json['mrpLabel'] as String?,
      savingsLabel: json['savingsLabel'] as String?,
    );
  }

  final String id;
  final String productId;
  final String name;
  final String storeName;
  final int price;
  final Color imageColor;
  final IconData placeholderIcon;
  final String? imageUrl;
  final String? shopId;
  final int? mrp;
  final int discountPercent;
  final String? quantityLabel;
  final double? rating;
  final int? reviewCount;
  final String? salePriceLabel;
  final String? mrpLabel;
  final String? savingsLabel;

  bool get hasDiscount => discountPercent > 0 && displaySalePrice != displayMrp;

  String get displaySalePrice => salePriceLabel ?? '₹$price';

  String get displayMrp =>
      mrpLabel ?? (mrp != null ? '₹$mrp' : displaySalePrice);

  ProductDetail toProductDetail() {
    return ProductDetail(
      id: productId,
      name: name,
      subtitle: quantityLabel ?? storeName,
      breadcrumbs: const ['Home', 'Wishlist'],
      imageColor: imageColor,
      placeholderIcon: placeholderIcon,
      imageUrl: imageUrl,
      galleryImageUrls: [?imageUrl],
      mrp: displayMrp,
      salePrice: displaySalePrice,
      discountPercent: discountPercent,
      savingsLabel: savingsLabel ?? '',
      rating: rating ?? 0,
      reviewCount: reviewCount ?? 0,
      quantityLabel: quantityLabel,
      seller: ProductSellerInfo(
        shopId: shopId ?? 'wishlist',
        name: storeName,
        rating: rating ?? 4.5,
        distance: '',
        imageColor: imageColor,
        placeholderIcon: placeholderIcon,
      ),
      fulfillmentOptions: const [
        ProductFulfillmentOption(
          type: ProductFulfillmentType.pickup,
          title: 'Pickup by Self',
          subtitle: 'No delivery charges',
        ),
      ],
    );
  }
}

int _parseAmount(String value) {
  return int.tryParse(value.replaceAll(RegExp(r'[^\d]'), '')) ?? 0;
}

class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.title,
    required this.date,
    required this.amount,
  });

  factory WalletTransaction.fromApi(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? 'CREDIT';
    final amountMinor = json['amountMinor'] as int? ?? 0;
    final rupees = (amountMinor / 100).round();
    return WalletTransaction(
      id: json['id'] as String? ?? '',
      title: json['description'] as String? ?? 'Wallet',
      date:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      amount: type == 'DEBIT' ? -rupees : rupees,
    );
  }

  final String id;
  final String title;
  final DateTime date;
  final int amount;
}

class FaqItem {
  const FaqItem({required this.question, required this.answer});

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

abstract final class ProfileGenders {
  static const options = ['Male', 'Female', 'Other', 'Prefer not to say'];
}

class ProfileState {
  const ProfileState({
    this.userId = '',
    this.name = '',
    this.phone = '',
    this.email = '',
    this.profileImageUrl,
    this.gender = '',
    this.dateOfBirth,
    this.isPremium = false,
    this.premiumPlanName,
    this.premiumStatus,
    this.premiumProvider,
    this.premiumStartsAt,
    this.premiumExpiresAt,
    this.premiumPriceMinor = 9900,
    this.preferences = const ProfilePreferences(),
    this.addresses = const [],
    this.favorites = const [],
    this.wishlist = const [],
    this.walletBalance = 0,
    this.transactions = const [],
    this.ordersCount = 0,
    this.isLoading = false,
    this.isLoaded = false,
    this.errorMessage,
  });

  final String userId;
  final String name;
  final String phone;
  final String email;
  final String? profileImageUrl;
  final String gender;
  final DateTime? dateOfBirth;
  final bool isPremium;
  final String? premiumPlanName;
  final String? premiumStatus;
  final String? premiumProvider;
  final DateTime? premiumStartsAt;
  final DateTime? premiumExpiresAt;
  final int premiumPriceMinor;
  final ProfilePreferences preferences;
  final List<SavedAddress> addresses;
  final List<FavoriteShop> favorites;
  final List<WishlistItem> wishlist;
  final int walletBalance;
  final List<WalletTransaction> transactions;
  final int ordersCount;
  final bool isLoading;
  final bool isLoaded;
  final String? errorMessage;

  int get premiumPriceRupees => (premiumPriceMinor / 100).round();

  bool get premiumIsWallet => (premiumProvider ?? '').toUpperCase() == 'WALLET';

  bool get premiumIsApple => (premiumProvider ?? '').toUpperCase() == 'APPLE';

  bool get premiumAutoRenews => isPremium && !premiumIsWallet;

  int get savedItemsCount =>
      favorites.isNotEmpty ? favorites.length : wishlist.length;

  ProfileState copyWith({
    String? userId,
    String? name,
    String? phone,
    String? email,
    String? profileImageUrl,
    String? gender,
    DateTime? dateOfBirth,
    bool? isPremium,
    String? premiumPlanName,
    String? premiumStatus,
    String? premiumProvider,
    DateTime? premiumStartsAt,
    DateTime? premiumExpiresAt,
    int? premiumPriceMinor,
    ProfilePreferences? preferences,
    List<SavedAddress>? addresses,
    List<FavoriteShop>? favorites,
    List<WishlistItem>? wishlist,
    int? walletBalance,
    List<WalletTransaction>? transactions,
    int? ordersCount,
    bool? isLoading,
    bool? isLoaded,
    String? errorMessage,
  }) {
    return ProfileState(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      gender: gender ?? this.gender,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      isPremium: isPremium ?? this.isPremium,
      premiumPlanName: premiumPlanName ?? this.premiumPlanName,
      premiumStatus: premiumStatus ?? this.premiumStatus,
      premiumProvider: premiumProvider ?? this.premiumProvider,
      premiumStartsAt: premiumStartsAt ?? this.premiumStartsAt,
      premiumExpiresAt: premiumExpiresAt ?? this.premiumExpiresAt,
      premiumPriceMinor: premiumPriceMinor ?? this.premiumPriceMinor,
      preferences: preferences ?? this.preferences,
      addresses: addresses ?? this.addresses,
      favorites: favorites ?? this.favorites,
      wishlist: wishlist ?? this.wishlist,
      walletBalance: walletBalance ?? this.walletBalance,
      transactions: transactions ?? this.transactions,
      ordersCount: ordersCount ?? this.ordersCount,
      isLoading: isLoading ?? this.isLoading,
      isLoaded: isLoaded ?? this.isLoaded,
      errorMessage: errorMessage,
    );
  }
}
