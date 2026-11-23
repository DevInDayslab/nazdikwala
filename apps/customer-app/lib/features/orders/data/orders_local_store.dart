import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_preferences.dart';
import '../../profile/data/wallet_local_store.dart';
import 'orders_models.dart';

const customerOrdersCacheKey = 'customer_orders_cache_v1';

class CachedCustomerOrders {
  const CachedCustomerOrders({
    required this.userId,
    this.activeOrders = const [],
    this.pastOrders = const [],
    this.reviews = const {},
    this.syncedAt,
  });

  final String userId;
  final List<ActiveOrder> activeOrders;
  final List<PastOrder> pastOrders;
  final Map<String, OrderReview> reviews;
  final DateTime? syncedAt;
}

class OrdersLocalStore {
  OrdersLocalStore(this._prefs);

  final SharedPreferences _prefs;

  String? get sessionUserId => _prefs.getString(customerSessionUserIdKey);

  CachedCustomerOrders? loadForActiveSession() {
    final userId = sessionUserId;
    if (userId == null || userId.isEmpty) {
      return null;
    }
    return _loadIfMatchesUser(userId);
  }

  CachedCustomerOrders? loadForUser(String userId) {
    if (userId.isEmpty) return null;
    return _loadIfMatchesUser(userId);
  }

  CachedCustomerOrders? _loadIfMatchesUser(String userId) {
    if (!_prefs.containsKey(customerOrdersCacheKey)) {
      return null;
    }
    final raw = _prefs.getString(customerOrdersCacheKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final cachedUserId = decoded['userId'] as String? ?? '';
      if (cachedUserId != userId) {
        return null;
      }
      final activeJson = decoded['activeOrders'] as List<dynamic>? ?? [];
      final pastJson = decoded['pastOrders'] as List<dynamic>? ?? [];
      final reviewsJson = decoded['reviews'] as Map<String, dynamic>? ?? {};
      return CachedCustomerOrders(
        userId: cachedUserId,
        activeOrders: activeJson
            .map((row) => _activeFromJson(row as Map<String, dynamic>))
            .toList(),
        pastOrders: pastJson
            .map((row) => _pastFromJson(row as Map<String, dynamic>))
            .toList(),
        reviews: reviewsJson.map(
          (key, value) => MapEntry(
            key,
            _reviewFromJson(value as Map<String, dynamic>),
          ),
        ),
        syncedAt: DateTime.tryParse(decoded['syncedAt'] as String? ?? ''),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSnapshot({
    required String userId,
    List<ActiveOrder>? activeOrders,
    List<PastOrder>? pastOrders,
    Map<String, OrderReview>? reviews,
  }) async {
    if (userId.isEmpty) return;
    final existing = _loadIfMatchesUser(userId);
    await save(
      userId,
      activeOrders: activeOrders ?? existing?.activeOrders ?? const [],
      pastOrders: pastOrders ?? existing?.pastOrders ?? const [],
      reviews: reviews ?? existing?.reviews ?? const {},
    );
  }

  Future<void> save(
    String userId, {
    required List<ActiveOrder> activeOrders,
    required List<PastOrder> pastOrders,
    required Map<String, OrderReview> reviews,
  }) async {
    if (userId.isEmpty) return;
    final payload = <String, dynamic>{
      'userId': userId,
      'syncedAt': DateTime.now().toUtc().toIso8601String(),
      'activeOrders': activeOrders.map(_activeToJson).toList(),
      'pastOrders': pastOrders.map(_pastToJson).toList(),
      'reviews': reviews.map(
        (key, value) => MapEntry(key, _reviewToJson(value)),
      ),
    };
    await _prefs.setString(customerOrdersCacheKey, jsonEncode(payload));
    await _prefs.setString(customerSessionUserIdKey, userId);
  }

  Future<void> prepareSessionUser(String userId) async {
    if (userId.isEmpty) return;
    final current = sessionUserId;
    if (current != null && current.isNotEmpty && current != userId) {
      await clear();
    }
  }

  Future<void> clear() async {
    await _prefs.remove(customerOrdersCacheKey);
  }

  static Map<String, dynamic> _activeToJson(ActiveOrder order) {
    return {
      'id': order.id,
      'orderNumber': order.orderNumber,
      'productName': order.productName,
      'sellerName': order.sellerName,
      'imageColorArgb': order.imageColor.toARGB32(),
      'currentStage': order.currentStage.name,
      'activityType': order.activityType.name,
      'locality': order.locality,
      'totalAmount': order.totalAmount,
      'placedAt': order.placedAt.toUtc().toIso8601String(),
      'imageUrl': order.imageUrl,
      'itemCount': order.itemCount,
      'etaMinutes': order.etaMinutes,
      'statusLabel': order.statusLabel,
      'showDetailedTracking': order.showDetailedTracking,
      'deliveredLabel': order.deliveredLabel,
      'savedAmount': order.savedAmount,
      'isFood': order.isFood,
      'shopId': order.shopId,
    };
  }

  static ActiveOrder _activeFromJson(Map<String, dynamic> json) {
    return ActiveOrder(
      id: json['id'] as String? ?? '',
      orderNumber: json['orderNumber'] as String? ?? '',
      productName: json['productName'] as String? ?? 'Order',
      sellerName: json['sellerName'] as String? ?? 'Shop',
      imageColor: Color(json['imageColorArgb'] as int? ?? 0xFF334155),
      placeholderIcon: LucideIcons.package,
      currentStage: _orderStage(json['currentStage'] as String?),
      activityType: _activityType(json['activityType'] as String?),
      locality: json['locality'] as String? ?? 'Near you',
      totalAmount: json['totalAmount'] as int? ?? 0,
      placedAt:
          DateTime.tryParse(json['placedAt'] as String? ?? '') ??
          DateTime.now(),
      imageUrl: json['imageUrl'] as String?,
      itemCount: json['itemCount'] as int?,
      etaMinutes: json['etaMinutes'] as int?,
      statusLabel: json['statusLabel'] as String?,
      showDetailedTracking: json['showDetailedTracking'] as bool? ?? false,
      deliveredLabel: json['deliveredLabel'] as String?,
      savedAmount: json['savedAmount'] as int?,
      isFood: json['isFood'] as bool? ?? false,
      shopId: json['shopId'] as String?,
    );
  }

  static Map<String, dynamic> _pastToJson(PastOrder order) {
    return {
      'id': order.id,
      'storeName': order.storeName,
      'date': order.date.toUtc().toIso8601String(),
      'itemCount': order.itemCount,
      'totalAmount': order.totalAmount,
      'imageColorArgb': order.imageColor.toARGB32(),
      'status': order.status.name,
      'activityType': order.activityType.name,
      'locality': order.locality,
      'imageUrl': order.imageUrl,
      'rating': order.rating,
      'savedAmount': order.savedAmount,
      'isFood': order.isFood,
      'statusMessage': order.statusMessage,
      'shopId': order.shopId,
    };
  }

  static PastOrder _pastFromJson(Map<String, dynamic> json) {
    return PastOrder(
      id: json['id'] as String? ?? '',
      storeName: json['storeName'] as String? ?? 'Shop',
      date:
          DateTime.tryParse(json['date'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      itemCount: json['itemCount'] as int? ?? 1,
      totalAmount: json['totalAmount'] as int? ?? 0,
      imageColor: Color(json['imageColorArgb'] as int? ?? 0xFF334155),
      placeholderIcon: LucideIcons.package,
      status: _pastStatus(json['status'] as String?),
      activityType: _activityType(json['activityType'] as String?),
      locality: json['locality'] as String? ?? 'Near you',
      imageUrl: json['imageUrl'] as String?,
      rating: json['rating'] as int?,
      savedAmount: json['savedAmount'] as int?,
      isFood: json['isFood'] as bool? ?? false,
      statusMessage: json['statusMessage'] as String?,
      shopId: json['shopId'] as String?,
    );
  }

  static Map<String, dynamic> _reviewToJson(OrderReview review) {
    return {
      'orderId': review.orderId,
      'rating': review.rating,
      'comment': review.comment,
    };
  }

  static OrderReview _reviewFromJson(Map<String, dynamic> json) {
    return OrderReview(
      orderId: json['orderId'] as String? ?? '',
      rating: json['rating'] as int? ?? 0,
      comment: json['comment'] as String?,
    );
  }

  static OrderStage _orderStage(String? raw) {
    return OrderStage.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => OrderStage.confirmed,
    );
  }

  static OrderActivityType _activityType(String? raw) {
    return OrderActivityType.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => OrderActivityType.delivery,
    );
  }

  static PastOrderStatus _pastStatus(String? raw) {
    return PastOrderStatus.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => PastOrderStatus.completed,
    );
  }
}

final ordersLocalStoreProvider = Provider<OrdersLocalStore>((ref) {
  return OrdersLocalStore(ref.watch(sharedPreferencesProvider));
});
