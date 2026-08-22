import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/operating_hours_local_store.dart';
import '../domain/operating_hours.dart';

class OperatingHoursNotifier extends Notifier<OperatingHoursConfig> {
  OperatingHoursLocalStore get _store =>
      ref.read(operatingHoursLocalStoreProvider);

  @override
  OperatingHoursConfig build() => _store.load();

  Future<void> setAutoAvailabilityEnabled(bool enabled) async {
    final next = state.copyWith(autoAvailabilityEnabled: enabled);
    state = next;
    await _store.save(next);
  }

  Future<void> setManualOnline(bool online) async {
    final next = state.copyWith(manualOnline: online);
    state = next;
    await _store.save(next);
  }

  /// Takes manual control of storefront availability (disables auto schedule).
  Future<void> setManualAvailability(bool online) async {
    final next = state.copyWith(
      autoAvailabilityEnabled: false,
      manualOnline: online,
    );
    state = next;
    await _store.save(next);
  }

  Future<void> updateDay(DaySchedule day) async {
    final next = state.withDay(day);
    state = next;
    await _store.save(next);
  }

  Future<void> setLunchBreakEnabled(bool enabled) async {
    final next = state.copyWith(
      lunchBreak: state.lunchBreak.copyWith(enabled: enabled),
    );
    state = next;
    await _store.save(next);
  }

  Future<void> setLunchBreakTimes({
    required int fromMinutes,
    required int untilMinutes,
  }) async {
    final next = state.copyWith(
      lunchBreak: state.lunchBreak.copyWith(
        fromMinutes: fromMinutes,
        untilMinutes: untilMinutes,
      ),
    );
    state = next;
    await _store.save(next);
  }

  Future<void> replaceAll(OperatingHoursConfig config) async {
    state = config;
    await _store.save(config);
  }
}

final operatingHoursProvider =
    NotifierProvider<OperatingHoursNotifier, OperatingHoursConfig>(
      OperatingHoursNotifier.new,
    );
