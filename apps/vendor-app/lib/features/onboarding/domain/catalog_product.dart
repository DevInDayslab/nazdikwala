import 'vendor_business_category.dart';

/// Master-catalogue item shown during vendor onboarding catalog setup.
///
/// Local selection only until catalogue APIs are wired; amounts are display MRP
/// for shop items or starting price for service offerings.
class CatalogProduct {
  const CatalogProduct({
    required this.id,
    required this.name,
    required this.mrpRupees,
    required this.filterId,
  });

  final String id;
  final String name;
  final int mrpRupees;
  final String filterId;
}

class CategoryCatalog {
  const CategoryCatalog({
    required this.filters,
    required this.products,
    required this.searchHint,
    required this.isService,
  });

  final List<String> filters;
  final List<CatalogProduct> products;
  final String searchHint;
  final bool isService;

  bool get showBillingBaba => !isService;
}

abstract final class CatalogSetupMockData {
  static CategoryCatalog forCategoryId(String categoryId) {
    return _catalogs[categoryId] ?? _otherCatalog;
  }

  static const _otherCatalog = CategoryCatalog(
    filters: ['All', 'Popular'],
    searchHint: 'Search your items',
    isService: false,
    products: [
      CatalogProduct(
        id: 'other-item-1',
        name: 'Custom item 1',
        mrpRupees: 99,
        filterId: 'Popular',
      ),
      CatalogProduct(
        id: 'other-item-2',
        name: 'Custom item 2',
        mrpRupees: 149,
        filterId: 'Popular',
      ),
    ],
  );

  static const _catalogs = <String, CategoryCatalog>{
    'grocery-kirana': CategoryCatalog(
      filters: ['All', 'Dairy', 'Snacks', 'Staples'],
      searchHint: 'Search Amul Milk, Parle, Maggi...',
      isService: false,
      products: [
        CatalogProduct(
          id: 'amul-milk-500',
          name: 'Amul Milk 500ml',
          mrpRupees: 30,
          filterId: 'Dairy',
        ),
        CatalogProduct(
          id: 'parle-g-100',
          name: 'Parle-G 100g',
          mrpRupees: 10,
          filterId: 'Snacks',
        ),
        CatalogProduct(
          id: 'maggi-2min',
          name: 'Maggi 2-Min',
          mrpRupees: 14,
          filterId: 'Snacks',
        ),
        CatalogProduct(
          id: 'tata-salt-1kg',
          name: 'Tata Salt 1kg',
          mrpRupees: 28,
          filterId: 'Staples',
        ),
      ],
    ),
    'fruits-vegetables': CategoryCatalog(
      filters: ['All', 'Fruits', 'Vegetables'],
      searchHint: 'Search Tomato',
      isService: false,
      products: [
        CatalogProduct(
          id: 'tomato-1kg',
          name: 'Tomato 1kg',
          mrpRupees: 40,
          filterId: 'Vegetables',
        ),
        CatalogProduct(
          id: 'onion-1kg',
          name: 'Onion 1kg',
          mrpRupees: 35,
          filterId: 'Vegetables',
        ),
        CatalogProduct(
          id: 'banana-dozen',
          name: 'Banana 1 dozen',
          mrpRupees: 50,
          filterId: 'Fruits',
        ),
        CatalogProduct(
          id: 'apple-1kg',
          name: 'Apple 1kg',
          mrpRupees: 180,
          filterId: 'Fruits',
        ),
      ],
    ),
    'pharmacy-chemist': CategoryCatalog(
      filters: ['All', 'OTC', 'Personal care'],
      searchHint: 'Search Crocin',
      isService: false,
      products: [
        CatalogProduct(
          id: 'crocin-650',
          name: 'Crocin 650',
          mrpRupees: 30,
          filterId: 'OTC',
        ),
        CatalogProduct(
          id: 'dettol-550',
          name: 'Dettol 550ml',
          mrpRupees: 110,
          filterId: 'Personal care',
        ),
        CatalogProduct(
          id: 'vicks-vaporub',
          name: 'Vicks VapoRub 25g',
          mrpRupees: 55,
          filterId: 'OTC',
        ),
      ],
    ),
    'electronics-mobiles': CategoryCatalog(
      filters: ['All', 'Mobiles', 'Accessories'],
      searchHint: 'Search earbuds',
      isService: false,
      products: [
        CatalogProduct(
          id: 'usb-cable',
          name: 'USB-C Cable',
          mrpRupees: 199,
          filterId: 'Accessories',
        ),
        CatalogProduct(
          id: 'earbuds',
          name: 'Wireless Earbuds',
          mrpRupees: 999,
          filterId: 'Accessories',
        ),
        CatalogProduct(
          id: 'power-bank',
          name: 'Power Bank 10000mAh',
          mrpRupees: 1299,
          filterId: 'Accessories',
        ),
      ],
    ),
    'fashion-clothing': CategoryCatalog(
      filters: ['All', 'Men', 'Women'],
      searchHint: 'Search kurta',
      isService: false,
      products: [
        CatalogProduct(
          id: 'cotton-tee',
          name: 'Cotton T-Shirt',
          mrpRupees: 399,
          filterId: 'Men',
        ),
        CatalogProduct(
          id: 'kurti',
          name: 'Printed Kurti',
          mrpRupees: 699,
          filterId: 'Women',
        ),
        CatalogProduct(
          id: 'jeans',
          name: 'Slim Fit Jeans',
          mrpRupees: 999,
          filterId: 'Men',
        ),
      ],
    ),
    'footwear': CategoryCatalog(
      filters: ['All', 'Casual', 'Formal'],
      searchHint: 'Search sandals',
      isService: false,
      products: [
        CatalogProduct(
          id: 'sports-shoes',
          name: 'Sports Shoes',
          mrpRupees: 1499,
          filterId: 'Casual',
        ),
        CatalogProduct(
          id: 'sandals',
          name: 'Everyday Sandals',
          mrpRupees: 499,
          filterId: 'Casual',
        ),
        CatalogProduct(
          id: 'formal-shoes',
          name: 'Formal Leather Shoes',
          mrpRupees: 1899,
          filterId: 'Formal',
        ),
      ],
    ),
    'hardware-paints': CategoryCatalog(
      filters: ['All', 'Tools', 'Paints'],
      searchHint: 'Search paint',
      isService: false,
      products: [
        CatalogProduct(
          id: 'hammer',
          name: 'Claw Hammer',
          mrpRupees: 250,
          filterId: 'Tools',
        ),
        CatalogProduct(
          id: 'asian-paint-1l',
          name: 'Emulsion Paint 1L',
          mrpRupees: 450,
          filterId: 'Paints',
        ),
        CatalogProduct(
          id: 'screw-pack',
          name: 'Screw Assortment Pack',
          mrpRupees: 120,
          filterId: 'Tools',
        ),
      ],
    ),
    'home-decor': CategoryCatalog(
      filters: ['All', 'Lighting', 'Decor'],
      searchHint: 'Search lamp',
      isService: false,
      products: [
        CatalogProduct(
          id: 'table-lamp',
          name: 'Table Lamp',
          mrpRupees: 799,
          filterId: 'Lighting',
        ),
        CatalogProduct(
          id: 'wall-frame',
          name: 'Wall Photo Frame',
          mrpRupees: 349,
          filterId: 'Decor',
        ),
        CatalogProduct(
          id: 'cushion-cover',
          name: 'Cushion Cover Set',
          mrpRupees: 499,
          filterId: 'Decor',
        ),
      ],
    ),
    'stationery-books': CategoryCatalog(
      filters: ['All', 'Stationery', 'Books'],
      searchHint: 'Search notebook',
      isService: false,
      products: [
        CatalogProduct(
          id: 'notebook-a4',
          name: 'A4 Notebook',
          mrpRupees: 60,
          filterId: 'Stationery',
        ),
        CatalogProduct(
          id: 'pen-pack',
          name: 'Ball Pen Pack (10)',
          mrpRupees: 50,
          filterId: 'Stationery',
        ),
        CatalogProduct(
          id: 'novel',
          name: 'Bestsellers Paperback',
          mrpRupees: 299,
          filterId: 'Books',
        ),
      ],
    ),
    // Food vertical uses a menu-grid layout (not retail list filters).
    'bakery-sweets': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search menu item',
      isService: false,
      products: [
        CatalogProduct(
          id: 'bread-loaf',
          name: 'Bread Loaf',
          mrpRupees: 40,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'gulab-jamun',
          name: 'Gulab Jamun',
          mrpRupees: 180,
          filterId: 'All',
        ),
      ],
    ),
    'restaurant-food': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search menu item',
      isService: false,
      products: [
        CatalogProduct(
          id: 'thali',
          name: 'Thali',
          mrpRupees: 120,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'paneer',
          name: 'Paneer',
          mrpRupees: 160,
          filterId: 'All',
        ),
      ],
    ),
    'cafe-beverages': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search menu item',
      isService: false,
      products: [
        CatalogProduct(
          id: 'cappuccino',
          name: 'Cappuccino',
          mrpRupees: 120,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'cold-coffee',
          name: 'Cold Coffee',
          mrpRupees: 140,
          filterId: 'All',
        ),
      ],
    ),
    'jewellery': CategoryCatalog(
      filters: ['All', 'Gold', 'Fashion'],
      searchHint: 'Search earrings',
      isService: false,
      products: [
        CatalogProduct(
          id: 'gold-earring',
          name: 'Gold Plated Earrings',
          mrpRupees: 1299,
          filterId: 'Fashion',
        ),
        CatalogProduct(
          id: 'silver-chain',
          name: 'Silver Chain',
          mrpRupees: 899,
          filterId: 'Fashion',
        ),
        CatalogProduct(
          id: 'bangle-set',
          name: 'Bangle Set',
          mrpRupees: 499,
          filterId: 'Fashion',
        ),
      ],
    ),
    'gifts-flowers': CategoryCatalog(
      filters: ['All', 'Flowers', 'Gifts'],
      searchHint: 'Search bouquet',
      isService: false,
      products: [
        CatalogProduct(
          id: 'rose-bouquet',
          name: 'Rose Bouquet',
          mrpRupees: 399,
          filterId: 'Flowers',
        ),
        CatalogProduct(
          id: 'gift-hamper',
          name: 'Gift Hamper',
          mrpRupees: 799,
          filterId: 'Gifts',
        ),
        CatalogProduct(
          id: 'teddy',
          name: 'Soft Toy',
          mrpRupees: 349,
          filterId: 'Gifts',
        ),
      ],
    ),
    // Service prices aligned with customer-app `ServicesMockData`.
    'plumbers': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'tap-repair',
          name: 'Tap repair',
          mrpRupees: 150,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'pipe-leakage',
          name: 'Pipe leakage fix',
          mrpRupees: 350,
          filterId: 'All',
        ),
      ],
    ),
    'electricians': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'fan-light',
          name: 'Fan / light repair',
          mrpRupees: 180,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'switchboard',
          name: 'Switchboard fix',
          mrpRupees: 250,
          filterId: 'All',
        ),
      ],
    ),
    'carpenters-furniture': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'door-hinge',
          name: 'Door hinge repair',
          mrpRupees: 299,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'shelf-install',
          name: 'Wall shelf install',
          mrpRupees: 499,
          filterId: 'All',
        ),
      ],
    ),
    'salons-grooming': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'haircut',
          name: 'Haircut',
          mrpRupees: 250,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'hair-spa',
          name: 'Hair spa',
          mrpRupees: 700,
          filterId: 'All',
        ),
      ],
    ),
    'tailoring-alterations': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'alteration',
          name: 'Alteration',
          mrpRupees: 120,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'blouse-stitch',
          name: 'Blouse stitching',
          mrpRupees: 450,
          filterId: 'All',
        ),
      ],
    ),
    'cooks-catering': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'one-meal',
          name: 'One meal (4 people)',
          mrpRupees: 600,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'full-day-cook',
          name: 'Full day cooking',
          mrpRupees: 1200,
          filterId: 'All',
        ),
      ],
    ),
    'cleaning-pest-control': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'home-deep-clean',
          name: 'Home deep clean',
          mrpRupees: 1499,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'pest-control',
          name: 'General pest control',
          mrpRupees: 999,
          filterId: 'All',
        ),
      ],
    ),
    'ac-appliance-repair': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'ac-gas-fill',
          name: 'AC Gas Fill',
          mrpRupees: 800,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'fridge-repair',
          name: 'Fridge repair visit',
          mrpRupees: 399,
          filterId: 'All',
        ),
      ],
    ),
    'painters': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'room-paint',
          name: 'Single room paint',
          mrpRupees: 3499,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'touch-up',
          name: 'Wall touch-up',
          mrpRupees: 799,
          filterId: 'All',
        ),
      ],
    ),
    'movers-packers': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: '1bhk-shift',
          name: '1 BHK local shift',
          mrpRupees: 4999,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'packing-only',
          name: 'Packing service',
          mrpRupees: 1499,
          filterId: 'All',
        ),
      ],
    ),
    'maid-labour': CategoryCatalog(
      filters: ['All'],
      searchHint: 'Search service',
      isService: true,
      products: [
        CatalogProduct(
          id: 'part-time-maid',
          name: 'Part-time maid (per day)',
          mrpRupees: 300,
          filterId: 'All',
        ),
        CatalogProduct(
          id: 'labour-day',
          name: 'General labour (per day)',
          mrpRupees: 600,
          filterId: 'All',
        ),
      ],
    ),
  };

  /// Asset path convention for Phase 0 category images.
  static String categoryImageAsset(String categoryId) =>
      VendorBusinessCategories.byId(categoryId)?.imageAsset ??
      'assets/images/categories/other.png';
}
