class AdPlacement {
  const AdPlacement({
    required this.id,
    required this.campaignId,
    required this.vendorId,
    required this.adType,
    required this.title,
    required this.isSponsored,
    required this.label,
    this.imageUrl,
    this.bannerColor,
    this.productId,
    this.productName,
    this.productPriceMinor,
    this.vendorName,
    this.vendorLocality,
    this.distanceMeters,
  });

  final String id;
  final String campaignId;
  final String vendorId;
  final String adType;
  final String title;
  final bool isSponsored;
  final String label;
  final String? imageUrl;

  /// `#RRGGBB` when the picture is a finished banner, drawn with nothing on it.
  final String? bannerColor;
  final String? productId;
  final String? productName;
  final int? productPriceMinor;
  final String? vendorName;
  final String? vendorLocality;
  final double? distanceMeters;

  bool get isProduct => adType == 'SPONSORED_PRODUCT';

  factory AdPlacement.fromJson(Map<String, dynamic> json) {
    final vendor = json['vendor'] as Map<String, dynamic>?;
    final product = json['product'] as Map<String, dynamic>?;

    return AdPlacement(
      id: json['id'] as String? ?? '',
      campaignId: json['campaignId'] as String? ?? '',
      vendorId: json['vendorId'] as String? ?? vendor?['id'] as String? ?? '',
      adType: json['adType'] as String? ?? 'SPONSORED_VENDOR',
      title: json['title'] as String? ?? '',
      isSponsored: json['isSponsored'] as bool? ?? true,
      label: json['label'] as String? ?? 'Sponsored',
      imageUrl:
          json['imageUrl'] as String? ??
          product?['imageUrl'] as String? ??
          vendor?['coverImageUrl'] as String?,
      bannerColor:
          (json['design'] as Map<String, dynamic>?)?['color'] as String?,
      productId: product?['id'] as String?,
      productName: product?['name'] as String?,
      productPriceMinor: _asInt(product?['priceMinor']),
      vendorName: vendor?['name'] as String?,
      vendorLocality: vendor?['locality'] as String?,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
    );
  }
}

int? _asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}
