import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/routing/routes.dart';
import 'categories_models.dart';

abstract final class CategoriesMockData {
  static const _tile = Color(0xFFEEF6FA);
  static const _mint = Color(0xFFE7F6EA);
  static const _peach = Color(0xFFFFF1E4);
  static const _lilac = Color(0xFFF3EEFF);
  static const _pink = Color(0xFFFDE8F1);
  static const _cream = Color(0xFFFFF6E8);
  static const _sky = Color(0xFFE7F1FF);
  static const _sage = Color(0xFFE8F4EE);

  static const chips = [
    CategoryChipData(sectionId: 'shop', label: 'Shop'),
    CategoryChipData(sectionId: 'services', label: 'Services'),
    CategoryChipData(sectionId: 'food', label: 'Food'),
    CategoryChipData(sectionId: 'jobs', label: 'Jobs'),
    CategoryChipData(sectionId: 'spotlight', label: 'Spotlight'),
    CategoryChipData(sectionId: 'lifestyle', label: 'Lifestyle'),
    CategoryChipData(sectionId: 'experiences', label: 'Fun & Stay'),
  ];

  static const shopNearby = CategorySectionData(
    id: 'shop',
    title: 'Shop nearby',
    items: [
      CategoryTileData(
        id: 'grocery',
        label: 'Grocery',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.shoppingBasket,
        imageUrl: 'assets/images/home/seller_grocery.jpg',
        shopId: null,
        categorySlug: 'grocery-kirana',
      ),
      CategoryTileData(
        id: 'electronics',
        label: 'Electronics',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.tv,
        imageUrl: 'assets/images/home/product_iphone.jpg',
        shopId: null,
        categorySlug: 'electronics-mobiles',
      ),
      CategoryTileData(
        id: 'pharmacy',
        label: 'Pharmacy',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.pill,
        imageUrl: 'assets/images/home/seller_pharmacy.jpg',
        shopId: null,
        categorySlug: 'pharmacy-chemist',
      ),
      CategoryTileData(
        id: 'books',
        label: 'Books',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.bookOpen,
        imageUrl:
            'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400&q=80',
        shopId: null,
        categorySlug: 'stationery-books',
      ),
      CategoryTileData(
        id: 'tailoring',
        label: 'Tailoring',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.scissors,
        imageUrl: 'assets/images/home/seller_tailor.jpg',
        categorySlug: 'tailoring-alterations',
      ),
      CategoryTileData(
        id: 'fashion',
        label: 'Fashion',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.shirt,
        imageUrl: 'assets/images/home/product_shoes.jpg',
        categorySlug: 'fashion-clothing',
      ),
      CategoryTileData(
        id: 'daily-needs',
        label: 'Daily needs',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.leaf,
        imageUrl:
            'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=400&q=80',
        categorySlug: 'fruits-vegetables',
      ),
      CategoryTileData(
        id: 'more-shops',
        label: 'All shops',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.store,
        imageUrl: 'assets/images/home/category_shop.png',
        route: AppRoutes.shopsNearYou,
      ),
    ],
  );

  static const homeServices = CategorySectionData(
    id: 'services',
    title: 'Home services',
    items: [
      CategoryTileData(
        id: 'plumbers',
        label: 'Plumbers',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.wrench,
        imageUrl:
            'https://images.unsplash.com/photo-1503387762-592deb58ef4e?w=400&q=80',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'electricians',
        label: 'Electricians',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.zap,
        imageUrl:
            'https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=400&q=80',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'ac-repair',
        label: 'AC repair',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.airVent,
        imageUrl:
            'https://images.unsplash.com/photo-1631545806609-39a7252959d0?w=400&q=80',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'salons',
        label: 'Salons',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.sparkles,
        imageUrl: 'assets/images/home/seller_salon.jpg',
        categorySlug: 'salons-grooming',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'tailors',
        label: 'Tailors',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.scissors,
        imageUrl: 'assets/images/home/seller_tailor.jpg',
        categorySlug: 'tailoring-alterations',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'cooks',
        label: 'Cooks',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.chefHat,
        imageUrl:
            'https://images.unsplash.com/photo-1556910103-1c02745aae4d?w=400&q=80',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'home-salon',
        label: 'Home salon',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.sparkles,
        imageUrl:
            'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?w=400&q=80',
        route: AppRoutes.urbanServices,
      ),
      CategoryTileData(
        id: 'all-services',
        label: 'All services',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.wrench,
        imageUrl: 'assets/images/home/category_services.png',
        route: AppRoutes.urbanServices,
      ),
    ],
  );

  static const foodDining = CategorySectionData(
    id: 'food',
    title: 'Food & dining',
    items: [
      CategoryTileData(
        id: 'restaurants',
        label: 'Restaurants',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.utensils,
        imageUrl: 'assets/images/home/seller_restaurant.jpg',
        categorySlug: 'restaurant-food',
      ),
      CategoryTileData(
        id: 'dhabas',
        label: 'Dhabas',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.cookingPot,
        imageUrl:
            'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=400&q=80',
        categorySlug: 'restaurant-food',
      ),
      CategoryTileData(
        id: 'sweets',
        label: 'Sweets',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.cake,
        imageUrl:
            'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=400&q=80',
        categorySlug: 'bakery-sweets',
      ),
      CategoryTileData(
        id: 'late-night',
        label: 'Late night',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.moon,
        imageUrl: 'assets/images/home/category_food.png',
        lateNight: true,
      ),
    ],
  );

  static const jobsNearby = CategorySectionData(
    id: 'jobs',
    title: 'Jobs near you',
    items: [
      CategoryTileData(
        id: 'delivery-jobs',
        label: 'Delivery',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.bike,
        imageUrl:
            'https://images.unsplash.com/photo-1526367794366-89cd1553da7f?w=400&q=80',
        route: AppRoutes.jobsNearYou,
      ),
      CategoryTileData(
        id: 'kitchen-jobs',
        label: 'Kitchen',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.utensils,
        imageUrl:
            'https://images.unsplash.com/photo-1556910103-1c02745aae4d?w=400&q=80',
        route: AppRoutes.jobsNearYou,
      ),
      CategoryTileData(
        id: 'shop-staff',
        label: 'Shop staff',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.store,
        imageUrl: 'assets/images/home/seller_electronics.jpg',
        route: AppRoutes.jobsNearYou,
      ),
      CategoryTileData(
        id: 'part-time',
        label: 'Part-time',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.briefcase,
        imageUrl: 'assets/images/home/category_jobs.png',
        route: AppRoutes.jobsNearYou,
      ),
    ],
  );

  static const experiences = CategorySectionData(
    id: 'experiences',
    title: 'Fun & stay',
    items: [
      CategoryTileData(
        id: 'events',
        label: 'Events',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.ticket,
        imageUrl:
            'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?w=400&q=80',
        route: AppRoutes.localEvents,
      ),
      CategoryTileData(
        id: 'fun',
        label: 'Fun',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.partyPopper,
        imageUrl: 'assets/images/home/category_fun.png',
        route: AppRoutes.localEvents,
      ),
      CategoryTileData(
        id: 'hotels',
        label: 'Hotels',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.building2,
        imageUrl:
            'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=400&q=80',
        categorySlug: 'hotels-stays',
      ),
      CategoryTileData(
        id: 'pg',
        label: 'PG & rooms',
        backgroundColor: _tile,
        placeholderIcon: LucideIcons.bed,
        imageUrl: 'assets/images/home/category_stay.png',
        categorySlug: 'pg-rooms',
      ),
    ],
  );

  static const spotlightStores = [
    CategorySpotlightStore(
      id: 'shiv-electronics',
      title: 'Electronics',
      backgroundColor: _sky,
      placeholderIcon: LucideIcons.tv,
      imageUrl: 'assets/images/home/seller_electronics.jpg',
      shopId: 'shiv-electronics',
    ),
    CategorySpotlightStore(
      id: 'punjabi-dhaba',
      title: 'Punjabi Dhaba',
      backgroundColor: _peach,
      placeholderIcon: LucideIcons.utensils,
      imageUrl: 'assets/images/home/seller_restaurant.jpg',
      shopId: 'punjabi-dhaba',
    ),
    CategorySpotlightStore(
      id: 'fresh-mart',
      title: 'Fresh Mart',
      backgroundColor: _mint,
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl: 'assets/images/home/seller_grocery.jpg',
      shopId: 'fresh-mart',
    ),
    CategorySpotlightStore(
      id: 'style-studio',
      title: 'Style Studio',
      backgroundColor: _pink,
      placeholderIcon: LucideIcons.sparkles,
      imageUrl: 'assets/images/home/seller_salon.jpg',
      shopId: 'style-studio',
    ),
    CategorySpotlightStore(
      id: 'city-pharmacy',
      title: 'Pharmacy',
      backgroundColor: _sage,
      placeholderIcon: LucideIcons.pill,
      imageUrl: 'assets/images/home/seller_pharmacy.jpg',
      shopId: 'city-pharmacy',
    ),
  ];

  static const lifestylePicks = [
    CategorySpotlightStore(
      id: 'pharmacy-pick',
      title: 'Pharmacy',
      backgroundColor: _sage,
      placeholderIcon: LucideIcons.pill,
      imageUrl: 'assets/images/home/seller_pharmacy.jpg',
      shopId: 'city-pharmacy',
    ),
    CategorySpotlightStore(
      id: 'tailoring-pick',
      title: 'Tailoring',
      backgroundColor: _lilac,
      placeholderIcon: LucideIcons.scissors,
      imageUrl: 'assets/images/home/seller_tailor.jpg',
      shopId: 'maa-tailors',
    ),
    CategorySpotlightStore(
      id: 'fashion-pick',
      title: 'Fashion',
      backgroundColor: _sky,
      placeholderIcon: LucideIcons.shirt,
      imageUrl: 'assets/images/home/product_shoes.jpg',
      route: AppRoutes.shopsNearYou,
    ),
    CategorySpotlightStore(
      id: 'books-pick',
      title: 'Book store',
      backgroundColor: Color(0xFFEEF0F4),
      placeholderIcon: LucideIcons.bookOpen,
      imageUrl:
          'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400&q=80',
      shopId: 'book-world',
    ),
    CategorySpotlightStore(
      id: 'jobs-pick',
      title: 'Local jobs',
      backgroundColor: _lilac,
      placeholderIcon: LucideIcons.briefcase,
      imageUrl: 'assets/images/home/category_jobs.png',
      route: AppRoutes.jobsNearYou,
    ),
    CategorySpotlightStore(
      id: 'food-pick',
      title: 'Food nearby',
      backgroundColor: _cream,
      placeholderIcon: LucideIcons.utensils,
      imageUrl: 'assets/images/home/seller_restaurant.jpg',
      route: AppRoutes.punjabiDhaba,
    ),
    CategorySpotlightStore(
      id: 'events-pick',
      title: 'Events',
      backgroundColor: _pink,
      placeholderIcon: LucideIcons.ticket,
      imageUrl: 'assets/images/home/category_fun.png',
      route: AppRoutes.localEvents,
    ),
    CategorySpotlightStore(
      id: 'stay-pick',
      title: 'Stay',
      backgroundColor: _sky,
      placeholderIcon: LucideIcons.building2,
      imageUrl: 'assets/images/home/category_stay.png',
      route: '${AppRoutes.shopsNearYou}?category=hotels-stays',
    ),
  ];

  static const sections = [shopNearby, homeServices, foodDining, jobsNearby];
}
