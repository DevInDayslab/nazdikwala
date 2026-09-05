import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../discovery/data/vendor_ui_mapper.dart';
import '../../discovery/repository/discovery_repository.dart';
import '../../shops/data/shops_mock_data.dart';
import '../../shops/data/shops_models.dart';

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

bool isVendorUuid(String value) => _uuidPattern.hasMatch(value);

Future<ShopItem?> resolveShopFromQrId({
  required String shopId,
  required DiscoveryRepository repository,
  bool? useApi,
  double? lat,
  double? lng,
}) async {
  final apiMode = useApi ?? AppConfig.useApi;
  if (!apiMode) {
    return ShopsMockData.shopById(shopId);
  }

  try {
    final vendor = isVendorUuid(shopId)
        ? await repository.getVendor(shopId, lat: lat, lng: lng)
        : await repository.getVendorByCode(shopId, lat: lat, lng: lng);
    return VendorUiMapper.toShopItem(vendor);
  } on ApiException catch (error) {
    if (error.statusCode == 404) {
      return null;
    }
    rethrow;
  }
}
