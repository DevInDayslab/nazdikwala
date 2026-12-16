const listingCategories = [
  'Mobiles',
  'Electronics',
  'Furniture',
  'Vehicles',
  'Books & Study',
  'Fashion',
  'Home & Kitchen',
  'Other',
];

const listingConditions = ['New', 'Like New', 'Good', 'Fair'];

/// ₹ with Indian digit grouping: 1,25,000.
String formatRupees(int value) {
  final digits = value.toString();
  if (digits.length <= 3) return '₹$digits';
  final head = digits.substring(0, digits.length - 3);
  final grouped = head.replaceAllMapped(
    RegExp(r'\B(?=(\d{2})+(?!\d))'),
    (_) => ',',
  );
  return '₹$grouped,${digits.substring(digits.length - 3)}';
}

String listingAge(DateTime created) {
  final days = DateTime.now().difference(created).inDays;
  if (days < 1) return 'Today';
  if (days == 1) return 'Yesterday';
  return '$days days ago';
}

class ListingSeller {
  const ListingSeller({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.memberSince,
    required this.activeCount,
    required this.soldCount,
  });

  factory ListingSeller.fromJson(Map<String, dynamic> json) => ListingSeller(
    id: json['id'] as String,
    name: json['name'] as String,
    imageUrl: json['imageUrl'] as String?,
    memberSince: DateTime.parse(json['memberSince'] as String).toLocal(),
    activeCount: json['activeCount'] as int? ?? 0,
    soldCount: json['soldCount'] as int? ?? 0,
  );

  final String id;
  final String name;
  final String? imageUrl;
  final DateTime memberSince;
  final int activeCount;
  final int soldCount;
}

class Listing {
  const Listing({
    required this.id,
    required this.shortCode,
    required this.sellerId,
    required this.title,
    required this.description,
    required this.category,
    required this.condition,
    required this.price,
    required this.isFree,
    required this.images,
    required this.locality,
    required this.status,
    required this.isMine,
    required this.createdAt,
    this.distanceKm,
    this.latitude,
    this.longitude,
    this.seller,
  });

  factory Listing.fromJson(Map<String, dynamic> json) => Listing(
    id: json['id'] as String,
    shortCode: json['shortCode'] as String,
    sellerId: json['sellerId'] as String,
    title: json['title'] as String,
    description: json['description'] as String,
    category: json['category'] as String,
    condition: json['condition'] as String,
    price: json['price'] as int,
    isFree: json['isFree'] as bool,
    images: (json['images'] as List<dynamic>).cast<String>(),
    locality: json['locality'] as String,
    status: json['status'] as String,
    isMine: json['isMine'] as bool,
    createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    distanceKm: (json['distanceKm'] as num?)?.toDouble(),
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
    seller: json['seller'] == null
        ? null
        : ListingSeller.fromJson(json['seller'] as Map<String, dynamic>),
  );

  final String id;
  final String shortCode;
  final String sellerId;
  final String title;
  final String description;
  final String category;
  final String condition;
  final int price;
  final bool isFree;
  final List<String> images;
  final String locality;
  final String status;
  final bool isMine;
  final DateTime createdAt;
  final double? distanceKm;
  final double? latitude;
  final double? longitude;
  final ListingSeller? seller;

  String get priceLabel => isFree ? 'Free' : formatRupees(price);

  String get placeLabel =>
      distanceKm == null ? locality : '$distanceKm km • $locality';
}

/// The bit of a listing a chat shows: in its top bar and in inquiry cards.
class ListingSummary {
  const ListingSummary({
    required this.id,
    required this.title,
    required this.price,
    required this.isFree,
    this.imageUrl,
    required this.status,
    required this.isMine,
  });

  static ListingSummary? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    return ListingSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      price: json['price'] as int,
      isFree: json['isFree'] as bool,
      imageUrl: json['imageUrl'] as String?,
      status: json['status'] as String,
      isMine: json['isMine'] as bool,
    );
  }

  final String id;
  final String title;
  final int price;
  final bool isFree;
  final String? imageUrl;
  final String status;
  final bool isMine;

  String get priceLabel => isFree ? 'Free' : formatRupees(price);

  /// Null while the item can still be bought.
  String? get badge => switch (status) {
    'active' => null,
    'sold' => 'SOLD',
    'expired' => 'EXPIRED',
    'under_review' => 'UNDER REVIEW',
    _ => 'REMOVED',
  };
}

enum ListingSort {
  nearby('Nearest'),
  recent('Newest'),
  priceLow('Price: low to high', 'price_asc'),
  priceHigh('Price: high to low', 'price_desc');

  const ListingSort(this.label, [this._api]);

  final String label;
  final String? _api;

  String get apiValue => _api ?? name;
}

class ListingFilter {
  const ListingFilter({
    this.category,
    this.query = '',
    this.conditions = const {},
    this.freeOnly = false,
    this.minPrice,
    this.maxPrice,
    this.radiusKm,
    this.sort = ListingSort.nearby,
  });

  final String? category;
  final String query;
  final Set<String> conditions;
  final bool freeOnly;
  final int? minPrice;
  final int? maxPrice;
  final int? radiusKm;
  final ListingSort sort;

  /// How many choices in the filter sheet differ from the defaults.
  int get sheetCount => [
    conditions.isNotEmpty,
    freeOnly,
    minPrice != null || maxPrice != null,
    radiusKm != null,
    sort != ListingSort.nearby,
  ].where((set) => set).length;

  /// Nothing narrowed down: the feed shows its sections.
  bool get isDefault => category == null && query.isEmpty && sheetCount == 0;

  ListingFilter withCategory(String? value) => ListingFilter(
    category: value,
    query: query,
    conditions: conditions,
    freeOnly: freeOnly,
    minPrice: minPrice,
    maxPrice: maxPrice,
    radiusKm: radiusKm,
    sort: sort,
  );

  ListingFilter withQuery(String value) => ListingFilter(
    category: category,
    query: value.trim(),
    conditions: conditions,
    freeOnly: freeOnly,
    minPrice: minPrice,
    maxPrice: maxPrice,
    radiusKm: radiusKm,
    sort: sort,
  );

  Map<String, dynamic> toQuery() => {
    'category': ?category,
    if (query.isNotEmpty) 'q': query,
    if (conditions.isNotEmpty) 'conditions': conditions.join(','),
    'minPrice': ?minPrice,
    if (freeOnly) 'maxPrice': 0 else 'maxPrice': ?maxPrice,
    'radiusKm': ?radiusKm,
    'sort': sort.apiValue,
  };
}
