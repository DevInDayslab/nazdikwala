import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../data/delivery_contacts_repository.dart';
import '../domain/vendor_delivery_contact.dart';

final deliveryContactsRepositoryProvider = Provider<DeliveryContactsRepository>(
  (ref) => DeliveryContactsRepository(ref.watch(apiClientProvider)),
);

final deliveryContactsProvider =
    FutureProvider<List<VendorDeliveryContact>>((ref) async {
      if (!AppConfig.useApi) return const [];
      return ref.watch(deliveryContactsRepositoryProvider).list();
    });
