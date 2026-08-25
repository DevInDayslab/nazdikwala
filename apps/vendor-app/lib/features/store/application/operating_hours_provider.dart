import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../vendor/application/vendor_profile_provider.dart';
import '../data/operating_hours_local_store.dart';
import '../domain/operating_hours.dart';

class OperatingHoursNotifier extends Notifier<OperatingHoursConfig> {
  OperatingHoursLocalStore get _store =>
      ref.read(operatingHoursLocalStoreProvider);

  @override
  OperatingHoursConfig build() {
    final profile = ref.watch(myVendorProvider).asData?.value;
    if (AppConfig.useApi &&
        profile != null &&
        profile.operatingHours.isNotEmpty) {
      return profile.toOperatingHoursConfig();
    }
    return _store.load();
  }

  Future<void> _persistLocal(OperatingHoursConfig next) async {
    state = next;
    await _store.save(next);
  }

  Future<void> syncToApi() async {
    if (!AppConfig.useApi) return;
    final vendor = ref.read(myVendorProvider).asData?.value;
    if (vendor == null) return;
    await ref.read(vendorProfileProvider.notifier).saveOperatingHours(state);
  }

  Future<void> setAutoAvailabilityEnabled(bool enabled) async {
    await _persistLocal(state.copyWith(autoAvailabilityEnabled: enabled));
    await syncToApi();
  }

  Future<void> setManualOnline(bool online) async {
    await _persistLocal(state.copyWith(manualOnline: online));
  }

  /// Takes manual control of storefront availability (disables auto schedule).
  Future<void> setManualAvailability(bool online) async {
    await _persistLocal(
      state.copyWith(
        autoAvailabilityEnabled: false,
        manualOnline: online,
      ),
    );
  }

  Future<void> updateDay(DaySchedule day) async {
    await _persistLocal(state.withDay(day));
    await syncToApi();
  }

  Future<void> setLunchBreakEnabled(bool enabled) async {
    await _persistLocal(
      state.copyWith(
        lunchBreak: state.lunchBreak.copyWith(enabled: enabled),
      ),
    );
    await syncToApi();
  }

  Future<void> setLunchBreakTimes({
    required int fromMinutes,
    required int untilMinutes,
  }) async {
    await _persistLocal(
      state.copyWith(
        lunchBreak: state.lunchBreak.copyWith(
          fromMinutes: fromMinutes,
          untilMinutes: untilMinutes,
        ),
      ),
    );
    await syncToApi();
  }

  Future<void> replaceAll(OperatingHoursConfig config) async {
    await _persistLocal(config);
    await syncToApi();
  }
}

final operatingHoursProvider =
    NotifierProvider<OperatingHoursNotifier, OperatingHoursConfig>(
      OperatingHoursNotifier.new,
    );
