import '../../../core/constants/customer_preview_photos.dart';
import '../../orders/domain/vendor_order.dart';

enum VendorDashboardOrderStatus {
  pending,
  preparing,
  delivered,
  notAccepted,
  cancelled,
  rejected,
}

class VendorDashboardRecentOrder {
  const VendorDashboardRecentOrder({
    required this.orderId,
    required this.customerName,
    required this.orderNumber,
    required this.itemCount,
    required this.status,
    this.customerPhotoUrl,
    this.fulfillmentType = 'VENDOR_DELIVERY',
    this.orderStatus,
    this.paymentStatus,
    this.paymentMode,
    this.needsPreparation = true,
  });

  final String orderId;
  final String customerName;
  final String? customerPhotoUrl;
  final String orderNumber;
  final int itemCount;
  final VendorDashboardOrderStatus status;
  final String fulfillmentType;
  final String? orderStatus;
  final String? paymentStatus;
  final String? paymentMode;
  final bool needsPreparation;

  String get fulfillmentLabel => vendorFulfillmentLabel(fulfillmentType);

  VendorOrderStatusChip get statusChip => resolveVendorOrderStatusChip(
        status: _listStatus,
        orderStatus: orderStatus,
        paymentMode: paymentMode,
        paymentStatus: paymentStatus,
        needsPreparation: needsPreparation,
        isPickup: vendorIsPickup(fulfillmentType),
      );

  VendorListOrderStatus get _listStatus => switch (status) {
        VendorDashboardOrderStatus.pending => VendorListOrderStatus.pending,
        VendorDashboardOrderStatus.preparing => VendorListOrderStatus.preparing,
        VendorDashboardOrderStatus.delivered => VendorListOrderStatus.delivered,
        VendorDashboardOrderStatus.notAccepted =>
          VendorListOrderStatus.notAccepted,
        VendorDashboardOrderStatus.cancelled => VendorListOrderStatus.cancelled,
        VendorDashboardOrderStatus.rejected => VendorListOrderStatus.rejected,
      };

  factory VendorDashboardRecentOrder.fromJson(Map<String, dynamic> json) {
    final statusRaw = json['orderStatus'] as String? ??
        json['status'] as String? ??
        'PENDING';
    return VendorDashboardRecentOrder(
      orderId: json['id'] as String? ?? json['orderId'] as String? ?? '',
      customerName: json['customerName'] as String? ?? 'Customer',
      customerPhotoUrl: json['customerPhotoUrl'] as String?,
      orderNumber: json['orderNumber'] as String? ?? '',
      itemCount: (json['itemCount'] as num?)?.toInt() ?? 1,
      status: VendorDashboardRecentOrder.statusFromApi(statusRaw),
      fulfillmentType: json['fulfillmentType'] as String? ?? 'VENDOR_DELIVERY',
      orderStatus: statusRaw,
      paymentStatus: json['paymentStatus'] as String?,
      paymentMode: json['paymentMode'] as String?,
      needsPreparation: json['needsPreparation'] as bool? ?? true,
    );
  }

  static VendorDashboardOrderStatus statusFromApi(String status) {
    return switch (status) {
      'PENDING_VENDOR_ACCEPTANCE' || 'pending' =>
        VendorDashboardOrderStatus.pending,
      'DELIVERED' || 'COMPLETED' || 'delivered' =>
        VendorDashboardOrderStatus.delivered,
      'EXPIRED' => VendorDashboardOrderStatus.notAccepted,
      'CANCELLED' => VendorDashboardOrderStatus.cancelled,
      'REJECTED' => VendorDashboardOrderStatus.rejected,
      _ => VendorDashboardOrderStatus.preparing,
    };
  }

  factory VendorDashboardRecentOrder.fromVendorOrder(VendorOrder order) {
    return VendorDashboardRecentOrder(
      orderId: order.id ?? '',
      customerName: order.customerName,
      customerPhotoUrl: order.customerPhotoUrl,
      orderNumber: order.orderNumber,
      itemCount: order.itemCount,
      status: switch (order.status) {
        VendorListOrderStatus.pending => VendorDashboardOrderStatus.pending,
        VendorListOrderStatus.delivered => VendorDashboardOrderStatus.delivered,
        VendorListOrderStatus.notAccepted =>
          VendorDashboardOrderStatus.notAccepted,
        VendorListOrderStatus.cancelled => VendorDashboardOrderStatus.cancelled,
        VendorListOrderStatus.rejected => VendorDashboardOrderStatus.rejected,
        _ => VendorDashboardOrderStatus.preparing,
      },
      fulfillmentType: order.fulfillmentType ?? 'VENDOR_DELIVERY',
      orderStatus: order.orderStatus,
      paymentStatus: order.paymentStatus,
      paymentMode: order.paymentMode,
      needsPreparation: order.needsPreparation,
    );
  }
}

class VendorDashboard {
  const VendorDashboard({
    required this.pendingRequestCount,
    required this.nextExpiryLabel,
    required this.todaysSales,
    required this.ordersToday,
    required this.catalogViews,
    required this.adSpend,
    required this.recentOrders,
    this.nextExpiryAt,
    this.isOnline = true,
  });

  final int pendingRequestCount;
  final String nextExpiryLabel;
  final DateTime? nextExpiryAt;
  final String todaysSales;
  final String ordersToday;
  final String catalogViews;
  final String adSpend;
  final bool isOnline;
  final List<VendorDashboardRecentOrder> recentOrders;

  VendorDashboard copyWith({
    int? pendingRequestCount,
    String? nextExpiryLabel,
    DateTime? nextExpiryAt,
    bool clearNextExpiryAt = false,
    String? todaysSales,
    String? ordersToday,
    String? catalogViews,
    String? adSpend,
    bool? isOnline,
    List<VendorDashboardRecentOrder>? recentOrders,
  }) {
    return VendorDashboard(
      pendingRequestCount: pendingRequestCount ?? this.pendingRequestCount,
      nextExpiryLabel: nextExpiryLabel ?? this.nextExpiryLabel,
      nextExpiryAt: clearNextExpiryAt ? null : (nextExpiryAt ?? this.nextExpiryAt),
      todaysSales: todaysSales ?? this.todaysSales,
      ordersToday: ordersToday ?? this.ordersToday,
      catalogViews: catalogViews ?? this.catalogViews,
      adSpend: adSpend ?? this.adSpend,
      isOnline: isOnline ?? this.isOnline,
      recentOrders: recentOrders ?? this.recentOrders,
    );
  }

  factory VendorDashboard.fromJson(Map<String, dynamic> json) {
    final metrics = json['metrics'];
    Map<String, dynamic>? metricsMap;
    if (metrics is Map<String, dynamic>) {
      metricsMap = metrics;
    } else if (metrics is Map) {
      metricsMap = Map<String, dynamic>.from(metrics);
    }

    final rawRecent = json['recentOrders'] ?? metricsMap?['recentOrders'];
    final recent = <VendorDashboardRecentOrder>[];
    if (rawRecent is List) {
      for (final entry in rawRecent) {
        if (entry is Map<String, dynamic>) {
          recent.add(VendorDashboardRecentOrder.fromJson(entry));
        } else if (entry is Map) {
          recent.add(
            VendorDashboardRecentOrder.fromJson(
              Map<String, dynamic>.from(entry),
            ),
          );
        }
      }
    }

    final nextExpiryAt = _parseDateTime(
      json['nextExpiryAt'] ?? metricsMap?['nextExpiryAt'],
    );

    return VendorDashboard(
      pendingRequestCount: _readInt(
        json,
        metricsMap,
        const ['pendingRequestCount', 'pendingCount'],
      ),
      nextExpiryAt: nextExpiryAt,
      nextExpiryLabel: json['nextExpiryLabel'] as String? ??
          metricsMap?['nextExpiryLabel'] as String? ??
          formatExpiryLabel(nextExpiryAt),
      todaysSales: _formatMetric(
        json['todaysSalesMinor'] ??
            json['todaySalesMinor'] ??
            metricsMap?['todaysSalesMinor'] ??
            metricsMap?['todaySalesMinor'],
        fallback: json['todaysSales'] as String? ??
            metricsMap?['todaysSales'] as String?,
      ),
      ordersToday:
          '${_readInt(json, metricsMap, const ['ordersToday', 'ordersCount'])}',
      catalogViews:
          '${_readInt(json, metricsMap, const ['catalogViews', 'catalogProductCount', 'productCount'])}',
      adSpend: _formatMetric(
        json['adSpendMinor'] ?? metricsMap?['adSpendMinor'],
        fallback:
            json['adSpend'] as String? ?? metricsMap?['adSpend'] as String?,
      ),
      isOnline: json['isOnline'] as bool? ??
          metricsMap?['isOnline'] as bool? ??
          true,
      recentOrders: recent,
    );
  }

  static int _readInt(
    Map<String, dynamic> json,
    Map<String, dynamic>? metricsMap,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key] ?? metricsMap?[key];
      if (value is num) return value.toInt();
    }
    return 0;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static String formatExpiryLabel(DateTime? expiresAt) {
    if (expiresAt == null) return '--';
    final remaining = expiresAt.difference(DateTime.now());
    if (remaining.isNegative) return 'Expired';
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      return '${hours}h ${mins}m';
    }
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')} mins';
  }

  static String _formatMetric(dynamic minor, {String? fallback}) {
    if (fallback != null && fallback.isNotEmpty) return fallback;
    if (minor is num) {
      final rupees = minor / 100;
      if (rupees == rupees.roundToDouble()) {
        return '₹${rupees.round()}';
      }
      return '₹${rupees.toStringAsFixed(2)}';
    }
    return '₹0';
  }

  static VendorDashboard preview = VendorDashboard(
    pendingRequestCount: 2,
    nextExpiryLabel: '03:45 mins',
    todaysSales: '₹12,450',
    ordersToday: '18',
    catalogViews: '342',
    adSpend: '₹150',
    isOnline: true,
    recentOrders: const [
      VendorDashboardRecentOrder(
        orderId: 'preview-1032',
        customerName: 'Rahul Sharma',
        customerPhotoUrl: CustomerPreviewPhotos.rahul,
        orderNumber: '#1032',
        itemCount: 2,
        status: VendorDashboardOrderStatus.pending,
      ),
      VendorDashboardRecentOrder(
        orderId: 'preview-1031',
        customerName: 'Priya Nair',
        customerPhotoUrl: CustomerPreviewPhotos.priya,
        orderNumber: '#1031',
        itemCount: 4,
        status: VendorDashboardOrderStatus.preparing,
      ),
      VendorDashboardRecentOrder(
        orderId: 'preview-1029',
        customerName: 'Aman Verma',
        customerPhotoUrl: CustomerPreviewPhotos.aman,
        orderNumber: '#1029',
        itemCount: 1,
        status: VendorDashboardOrderStatus.delivered,
      ),
    ],
  );
}

class VendorCoupon {
  const VendorCoupon({
    required this.id,
    required this.code,
    required this.discountPercent,
    required this.minOrderMinor,
    this.isActive = true,
  });

  final String id;
  final String code;
  final int discountPercent;
  final int minOrderMinor;
  final bool isActive;

  factory VendorCoupon.fromJson(Map<String, dynamic> json) {
    final discountType = json['discountType'] as String?;
    final discountValue = (json['discountValue'] as num?)?.toInt();
    final minimumOrderValue = json['minimumOrderValue'] as num?;

    return VendorCoupon(
      id: json['id'] as String? ?? '',
      code: json['code'] as String? ?? '',
      discountPercent: (json['discountPercent'] as num?)?.toInt() ??
          (discountType == 'PERCENTAGE' ? discountValue : null) ??
          0,
      minOrderMinor: (json['minOrderMinor'] as num?)?.toInt() ??
          (minimumOrderValue != null ? (minimumOrderValue * 100).round() : null) ??
          0,
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}
