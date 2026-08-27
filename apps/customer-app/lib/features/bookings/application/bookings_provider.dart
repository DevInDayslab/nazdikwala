import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/booking_models.dart';
import '../data/service_booking_repository.dart';
import '../data/table_booking_repository.dart';

final customerTableBookingsProvider =
    FutureProvider.autoDispose<List<TableBooking>>((ref) async {
  return ref.watch(tableBookingRepositoryProvider).listBookings();
});

final customerServiceBookingsProvider =
    FutureProvider.autoDispose<List<ServiceBooking>>((ref) async {
  return ref.watch(serviceBookingRepositoryProvider).listBookings();
});
