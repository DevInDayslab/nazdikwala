import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'home_feed_models.dart';

abstract final class HomeMockData {
  /// Sample brands until the backend exposes a brands endpoint.
  /// Tapping one runs a normal product search for its name.
  static const sampleBrands = [
    HomeBrand(
      name: 'Samsung',
      domain: 'samsung.com',
      logoAsset: 'assets/images/home/brands/samsung.png',
      color: Color(0xFF1428A0),
    ),
    HomeBrand(
      name: 'Apple',
      domain: 'apple.com',
      logoAsset: 'assets/images/home/brands/apple.png',
      color: Color(0xFF000000),
    ),
    HomeBrand(
      name: 'boAt',
      domain: 'boat-lifestyle.com',
      logoAsset: 'assets/images/home/brands/boat.png',
      color: Color(0xFFE5212E),
    ),
    HomeBrand(
      name: 'Xiaomi',
      domain: 'mi.com',
      logoAsset: 'assets/images/home/brands/xiaomi.png',
      color: Color(0xFFFF6900),
    ),
    HomeBrand(
      name: 'OnePlus',
      domain: 'oneplus.in',
      logoAsset: 'assets/images/home/brands/oneplus.png',
      color: Color(0xFFEB0028),
    ),
    HomeBrand(
      name: 'HP',
      domain: 'hp.com',
      logoAsset: 'assets/images/home/brands/hp.png',
      color: Color(0xFF0096D6),
    ),
    HomeBrand(
      name: 'Sony',
      domain: 'sony.co.in',
      logoAsset: 'assets/images/home/brands/sony.png',
      color: Color(0xFF000000),
    ),
    HomeBrand(
      name: 'Adidas',
      domain: 'adidas.co.in',
      logoAsset: 'assets/images/home/brands/adidas.png',
      color: Color(0xFF000000),
    ),
  ];

  static const sponsoredBanners = [
    HomeSponsoredBannerData(
      badgeLabel: 'SPONSORED',
      headline: 'Everything you need, delivered in minutes',
      subtitle: '10% off on your first grocery order',
      ctaLabel: 'Use Code',
      promoCode: 'NAZD10',
      etaLabel: '10 MINS',
    ),
    HomeSponsoredBannerData(
      badgeLabel: 'FESTIVE',
      headline: 'Big savings on electronics nearby',
      subtitle: 'Up to 40% off phones, TVs & more',
      ctaLabel: 'Use Code',
      promoCode: 'FEST40',
      etaLabel: 'TODAY',
      backgroundStart: Color(0xFF2D1B69),
      backgroundEnd: Color(0xFF1A1340),
      accentColor: Color(0xFFFBBF24),
    ),
    HomeSponsoredBannerData(
      badgeLabel: 'FOOD',
      headline: 'Craving something? Nearby kitchens are open',
      subtitle: 'Free delivery on your first food order',
      ctaLabel: 'Use Code',
      promoCode: 'FOOD50',
      etaLabel: '25 MINS',
      backgroundStart: Color(0xFF7C2D12),
      backgroundEnd: Color(0xFF431407),
      accentColor: Color(0xFFFB923C),
    ),
    HomeSponsoredBannerData(
      badgeLabel: 'SERVICES',
      headline: 'Book trusted local help in a tap',
      subtitle: 'AC repair, salon, plumbing & more',
      ctaLabel: 'Use Code',
      promoCode: 'HELP20',
      etaLabel: 'SAME DAY',
      backgroundStart: Color(0xFF064E3B),
      backgroundEnd: Color(0xFF022C22),
      accentColor: Color(0xFF34D399),
    ),
  ];

  static const topSellers = [
    HomeSellerItem(
      shopId: 'shiv-electronics',
      name: 'Shiv Electronics',
      category: 'Electronics Store',
      distance: '180 m',
      rating: 4.8,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      badgeLabel: 'Electronics',
      offerLabel: 'Up to 20% off',
      imageUrl: 'assets/images/home/seller_electronics.jpg',
    ),
    HomeSellerItem(
      shopId: 'punjabi-dhaba',
      name: 'Punjabi Dhaba',
      category: 'Restaurant',
      distance: '1.2 km',
      rating: 4.5,
      imageColor: Color(0xFFB45309),
      placeholderIcon: LucideIcons.utensils,
      offerLabel: 'Get 15% off',
      imageUrl: 'assets/images/home/seller_restaurant.jpg',
    ),
    HomeSellerItem(
      shopId: 'fresh-mart',
      name: 'Fresh Mart',
      category: 'Grocery',
      distance: '320 m',
      rating: 4.7,
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.shoppingBasket,
      badgeLabel: 'Nearby',
      offerLabel: 'Get 10% off',
      imageUrl: 'assets/images/home/seller_grocery.jpg',
    ),
    HomeSellerItem(
      shopId: 'style-studio',
      name: 'Style Studio',
      category: 'Salon',
      distance: '900 m',
      rating: 4.6,
      imageColor: Color(0xFFDB2777),
      placeholderIcon: LucideIcons.sparkles,
      offerLabel: 'Flat 20% off',
      imageUrl: 'assets/images/home/seller_salon.jpg',
    ),
    HomeSellerItem(
      shopId: 'city-pharmacy',
      name: 'City Pharmacy',
      category: 'Pharmacy',
      distance: '320 m',
      rating: 4.5,
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.pill,
      badgeLabel: 'Nearby',
      imageUrl: 'assets/images/home/seller_pharmacy.jpg',
    ),
    HomeSellerItem(
      shopId: 'maa-tailors',
      name: 'Maa Tailors',
      category: 'Tailoring',
      distance: '250 m',
      rating: 4.6,
      imageColor: Color(0xFF7C3AED),
      placeholderIcon: LucideIcons.scissors,
      badgeLabel: 'Nearby',
      imageUrl: 'assets/images/home/seller_tailor.jpg',
    ),
  ];

  static const topProducts = [
    HomeProductItem(
      id: 'iphone-15',
      name: 'iPhone 15 128GB',
      shortName: 'iPhone 15',
      originalPrice: '₹79,900',
      salePrice: '₹69,999',
      discountPercent: 12,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl: 'assets/images/home/product_iphone.jpg',
      shopId: 'shiv-electronics',
    ),
    HomeProductItem(
      id: 'fresh-vegetables-pack',
      name: 'Fresh Vegetables Pack',
      shortName: 'Fresh Veg',
      originalPrice: '₹199',
      salePrice: '₹149',
      discountPercent: 25,
      imageColor: Color(0xFF065F46),
      placeholderIcon: LucideIcons.leaf,
      imageUrl:
          'https://images.unsplash.com/photo-1540420773420-3366772f4999?w=600&q=80',
      shopId: 'fresh-mart',
    ),
    HomeProductItem(
      id: 'running-shoes',
      name: 'Running Shoes',
      shortName: 'Running Shoes',
      originalPrice: '₹4,999',
      salePrice: '₹3,499',
      discountPercent: 30,
      imageColor: Color(0xFFDC2626),
      placeholderIcon: LucideIcons.footprints,
      imageUrl: 'assets/images/home/product_shoes.jpg',
      shopId: 'style-studio',
    ),
    HomeProductItem(
      id: 'daily-essentials',
      name: 'Daily Essentials',
      shortName: 'Essentials',
      originalPrice: '₹399',
      salePrice: '₹299',
      discountPercent: 25,
      imageColor: Color(0xFF7C2D12),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=600&q=80',
      shopId: 'fresh-mart',
    ),
    HomeProductItem(
      id: 'smartphone-128gb',
      name: 'Smartphone 128GB',
      shortName: 'Smartphone',
      originalPrice: '₹24,999',
      salePrice: '₹19,999',
      discountPercent: 20,
      imageColor: Color(0xFF0F172A),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl: 'assets/images/home/product_phone.jpg',
      shopId: 'shiv-electronics',
    ),
    HomeProductItem(
      id: 'samsung-tv-43',
      name: 'Samsung TV 43"',
      shortName: 'Samsung TV',
      originalPrice: '₹42,999',
      salePrice: '₹32,999',
      discountPercent: 23,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1593359677879-a4bb92f829d1?w=600&q=80',
      shopId: 'shiv-electronics',
    ),
    HomeProductItem(
      id: 'wireless-earbuds',
      name: 'Wireless Earbuds',
      shortName: 'Earbuds',
      originalPrice: '₹2,999',
      salePrice: '₹1,999',
      discountPercent: 33,
      imageColor: Color(0xFF475569),
      placeholderIcon: LucideIcons.headphones,
      imageUrl:
          'https://images.unsplash.com/photo-1590658268037-6bf12165a8df?w=600&q=80',
      shopId: 'shiv-electronics',
    ),
    HomeProductItem(
      id: 'bluetooth-speaker',
      name: 'Bluetooth Speaker',
      shortName: 'Speaker',
      originalPrice: '₹3,499',
      salePrice: '₹2,499',
      discountPercent: 29,
      imageColor: Color(0xFF0F172A),
      placeholderIcon: LucideIcons.volume2,
      imageUrl:
          'https://images.unsplash.com/photo-1608043152269-423dbba4e7e1?w=600&q=80',
      shopId: 'shiv-electronics',
    ),
  ];

  static String trustHeadline(String city) {
    final location = city.trim().isNotEmpty ? city.trim() : 'your area';
    return 'Trusted by 10,000+ buyers across $location';
  }
}
