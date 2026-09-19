import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../domain/vendor_business_category.dart';

final platformCategoriesProvider =
    FutureProvider<List<VendorBusinessCategory>>((ref) async {
  if (!AppConfig.useApi) return const [];
  final body = await ref.watch(apiClientProvider).getJson('/v1/categories');
  final data = body['data'] as List<dynamic>? ?? [];
  return [
    for (final item in data)
      VendorBusinessCategory.fromApi(Map<String, dynamic>.from(item as Map)),
  ];
});
