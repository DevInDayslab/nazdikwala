class VisualSearchShopResult {
  const VisualSearchShopResult({
    required this.name,
    required this.rating,
    required this.distance,
    required this.stockStatus,
    required this.imageUrl,
  });

  final String name;
  final double rating;
  final String distance;
  final String stockStatus;
  final String imageUrl;
}

abstract final class VisualSearchMockData {
  static const statusLabel = 'Identifying product...';
  static const resultsCaption = '3 nearest shops with this item in stock';

  static const nearestShops = [
    VisualSearchShopResult(
      name: 'Shiv Electronics',
      rating: 4.7,
      distance: '180 m',
      stockStatus: 'In stock',
      imageUrl:
          'https://images.unsplash.com/photo-1631545806609-39a7252959d0?w=200&q=80',
    ),
  ];

  static const cameraBackgroundUrl =
      'https://images.unsplash.com/photo-1502086223501-7ea6ecd79368?w=800&q=80';
}
