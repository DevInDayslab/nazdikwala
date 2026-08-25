import '../data/orders_models.dart';

abstract class OrdersRepository {
  Future<List<ActiveOrder>> listActiveOrders();

  Future<List<PastOrder>> listPastOrders();

  Future<OrderDetail> getOrderDetail(String orderId);
}
