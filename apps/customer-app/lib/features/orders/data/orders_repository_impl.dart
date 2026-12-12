import '../../../core/network/api_client.dart';
import '../data/orders_api_models.dart';
import '../data/orders_models.dart';
import '../repository/orders_repository.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<ActiveOrder>> listActiveOrders() async {
    final body = await _apiClient.getJson(
      '/v1/orders',
      queryParameters: {'status': 'active', 'limit': 20},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map(
          (item) => OrdersApiMapper.toActiveOrder(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<List<PastOrder>> listPastOrders() async {
    final body = await _apiClient.getJson(
      '/v1/orders',
      queryParameters: {'status': 'past', 'limit': 20},
    );
    final data = body['data'] as List<dynamic>? ?? [];
    return data
        .map(
          (item) => OrdersApiMapper.toPastOrder(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<OrderDetail> getOrderDetail(String orderId) async {
    final body = await _apiClient.getJson('/v1/orders/$orderId');
    return OrdersApiMapper.toOrderDetail(body);
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required int rating,
    String? comment,
  }) async {
    await _apiClient.postJson(
      '/v1/orders/$orderId/reviews',
      body: {
        'rating': rating,
        if (comment != null && comment.isNotEmpty) 'comment': comment,
      },
    );
  }

  @override
  Future<void> createDispute({
    required String orderId,
    required String reason,
  }) async {
    await _apiClient.postJson(
      '/v1/orders/$orderId/disputes',
      body: {'reason': reason},
    );
  }

  @override
  Future<OrderDetail> cancelOrder({
    required String orderId,
    String? reason,
  }) async {
    final body = await _apiClient.postJson(
      '/v1/orders/$orderId/cancel',
      body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return OrdersApiMapper.toOrderDetail(body);
  }
}
