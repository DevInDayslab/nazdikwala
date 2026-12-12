import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/checkout_order_repository.dart';

final checkoutOrderRepositoryProvider = Provider<CheckoutOrderRepository>((
  ref,
) {
  return CheckoutOrderRepository(ref.watch(apiClientProvider));
});
