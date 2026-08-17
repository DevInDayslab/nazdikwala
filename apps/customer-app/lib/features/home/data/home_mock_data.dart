import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'home_feed_models.dart';

abstract final class HomeMockData {
  static const sponsoredBanner = HomeSponsoredBannerData(
    badgeLabel: 'SPONSORED',
    headline: 'Everything you need, delivered in minutes',
    subtitle: '10% off on your first grocery order',
    ctaLabel: 'Use Code',
    promoCode: 'NAZD10',
  );

  static const topSellers = [
    HomeSellerItem(
      name: 'Shiv Electronics',
      category: 'Electronics Store',
      distance: '180 m',
      rating: 4.8,
      imageColor: Color(0xFF1E293B),
      placeholderIcon: LucideIcons.tv,
      imageUrl:
          'https://images.unsplash.com/photo-1601529350150-fdfaa3d46974?w=400&q=80',
    ),
    HomeSellerItem(
      name: 'Maa Tailors',
      category: 'Tailoring',
      distance: '250 m',
      rating: 4.6,
      imageColor: Color(0xFF7C3AED),
      placeholderIcon: LucideIcons.scissors,
      imageUrl:
          'https://images.unsplash.com/photo-1558171813-4c088753af8f?w=400&q=80',
    ),
    HomeSellerItem(
      name: 'Fresh Mart',
      category: 'Grocery',
      distance: '320 m',
      rating: 4.7,
      imageColor: Color(0xFF059669),
      placeholderIcon: LucideIcons.shoppingBasket,
      imageUrl:
          'https://images.unsplash.com/photo-1604719312566-8912e9227c6a?w=400&q=80',
    ),
  ];

  static const topProducts = [
    HomeProductItem(
      id: 'iphone-15',
      name: 'iPhone 15 128GB',
      originalPrice: '₹79,900',
      salePrice: '₹69,999',
      discountPercent: 12,
      imageColor: Color(0xFF334155),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl:
          'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=400&q=80',
    ),
    HomeProductItem(
      id: 'smartphone-128gb',
      name: 'Smartphone 128GB',
      originalPrice: '₹24,999',
      salePrice: '₹19,999',
      discountPercent: 20,
      imageColor: Color(0xFF0F172A),
      placeholderIcon: LucideIcons.smartphone,
      imageUrl:
          'https://images.unsplash.com/photo-1610945415295-d9bbf078e59c?w=400&q=80',
    ),
    HomeProductItem(
      id: 'running-shoes',
      name: 'Running Shoes',
      originalPrice: '₹4,999',
      salePrice: '₹3,499',
      discountPercent: 30,
      imageColor: Color(0xFFDC2626),
      placeholderIcon: LucideIcons.footprints,
      imageUrl:
          'https://images.unsplash.com/photo-1542291026-7eec264c27ff?w=400&q=80',
    ),
  ];

  static const topBrands = [
    HomeBrandItem(name: 'Samsung', accentColor: Color(0xFF1428A0)),
    HomeBrandItem(name: 'Apple', accentColor: Color(0xFF1A1A1A)),
    HomeBrandItem(name: 'boAt', accentColor: Color(0xFFDC2626)),
    HomeBrandItem(name: 'Mi', accentColor: Color(0xFFFF6900)),
    HomeBrandItem(name: 'Realme', accentColor: Color(0xFFFACC15)),
    HomeBrandItem(name: 'HP', accentColor: Color(0xFF0096D6)),
    HomeBrandItem(name: 'Puma', accentColor: Color(0xFF1A1A1A)),
    HomeBrandItem(name: 'Adidas', accentColor: Color(0xFF1A1A1A)),
  ];

  static String trustHeadline(String city) {
    final location = city.isNotEmpty ? city : 'Bhopal';
    return 'Trusted by 10,000+ buyers across $location';
  }
}
