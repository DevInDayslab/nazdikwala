import '../../../core/config/app_config.dart';
import 'product_models.dart';
import 'products_mock_data.dart';

ProductDetail? localProductForRoute({
  required String productId,
  ProductDetail? extra,
  bool? useApi,
}) {
  if (extra != null) {
    return extra;
  }
  final apiMode = useApi ?? AppConfig.useApi;
  if (apiMode) {
    return null;
  }
  return ProductsMockData.tryDetailFor(productId);
}
