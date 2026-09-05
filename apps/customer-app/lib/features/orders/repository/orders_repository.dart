import '../data/orders_models.dart';

abstract class OrdersRepository {
  Future<List<ActiveOrder>> listActiveOrders();

  Future<List<PastOrder>> listPastOrders();

  Future<OrderDetail> getOrderDetail(String orderId);

  Future<void> submitReview({
    required String orderId,
    required int rating,
    String? comment,
  });

  Future<void> createDispute({
    required String orderId,
    required String reason,
  });

  Future<OrderDetail> cancelOrder({
    required String orderId,
    String? reason,
  });
}
