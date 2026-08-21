enum Weekday {
  monday,
  tuesday,
  wednesday,
  thursday,
  friday,
  saturday,
  sunday;

  String get label => switch (this) {
    Weekday.monday => 'Monday',
    Weekday.tuesday => 'Tuesday',
    Weekday.wednesday => 'Wednesday',
    Weekday.thursday => 'Thursday',
    Weekday.friday => 'Friday',
    Weekday.saturday => 'Saturday',
    Weekday.sunday => 'Sunday',
  };

  static Weekday fromDateTime(DateTime date) {
    // DateTime.weekday: Mon=1 … Sun=7
    return Weekday.values[date.weekday - 1];
  }
}

/// Minutes since midnight (0–1439).
class DaySchedule {
  const DaySchedule({
    required this.day,
    required this.isClosed,
    this.openMinutes = 9 * 60,
    this.closeMinutes = 22 * 60 + 30,
  });

  final Weekday day;
  final bool isClosed;
  final int openMinutes;
  final int closeMinutes;

  DaySchedule copyWith({
    Weekday? day,
    bool? isClosed,
    int? openMinutes,
    int? closeMinutes,
  }) {
    return DaySchedule(
      day: day ?? this.day,
      isClosed: isClosed ?? this.isClosed,
      openMinutes: openMinutes ?? this.openMinutes,
      closeMinutes: closeMinutes ?? this.closeMinutes,
    );
  }

  String get rangeLabel {
    if (isClosed) return 'CLOSED';
    return '${_formatMinutes(openMinutes)} – ${_formatMinutes(closeMinutes)}';
  }

  bool isOpenAt(int minutesOfDay) {
    if (isClosed) return false;
    if (openMinutes == closeMinutes) return false;
    if (openMinutes < closeMinutes) {
      return minutesOfDay >= openMinutes && minutesOfDay < closeMinutes;
    }
    // Overnight window (e.g. 22:00 – 02:00).
    return minutesOfDay >= openMinutes || minutesOfDay < closeMinutes;
  }

  Map<String, dynamic> toJson() {
    return {
      'day': day.name,
      'isClosed': isClosed,
      'openMinutes': openMinutes,
      'closeMinutes': closeMinutes,
    };
  }

  factory DaySchedule.fromJson(Map<String, dynamic> json) {
    final dayName = json['day'] as String? ?? Weekday.monday.name;
    final day = Weekday.values.firstWhere(
      (value) => value.name == dayName,
      orElse: () => Weekday.monday,
    );
    return DaySchedule(
      day: day,
      isClosed: json['isClosed'] as bool? ?? false,
      openMinutes: (json['openMinutes'] as num?)?.toInt() ?? 9 * 60,
      closeMinutes: (json['closeMinutes'] as num?)?.toInt() ?? 22 * 60 + 30,
    );
  }

  static String _formatMinutes(int minutes) => formatMinutesOfDay(minutes);
}

/// Formats minutes-since-midnight as `hh:mm AM/PM`.
String formatMinutesOfDay(int minutes) {
  final clamped = minutes.clamp(0, 24 * 60 - 1);
  final hour24 = clamped ~/ 60;
  final minute = clamped % 60;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final mm = minute.toString().padLeft(2, '0');
  final hh = hour12.toString().padLeft(2, '0');
  return '$hh:$mm $period';
}

/// Daily lunch window when the storefront should show Offline.
class LunchBreak {
  const LunchBreak({
    this.enabled = false,
    this.fromMinutes = 14 * 60,
    this.untilMinutes = 16 * 60,
  });

  final bool enabled;
  final int fromMinutes;
  final int untilMinutes;

  LunchBreak copyWith({bool? enabled, int? fromMinutes, int? untilMinutes}) {
    return LunchBreak(
      enabled: enabled ?? this.enabled,
      fromMinutes: fromMinutes ?? this.fromMinutes,
      untilMinutes: untilMinutes ?? this.untilMinutes,
    );
  }

  bool covers(int minutesOfDay) {
    if (!enabled) return false;
    if (fromMinutes == untilMinutes) return false;
    if (fromMinutes < untilMinutes) {
      return minutesOfDay >= fromMinutes && minutesOfDay < untilMinutes;
    }
    // Overnight window (unlikely for lunch, but keep consistent).
    return minutesOfDay >= fromMinutes || minutesOfDay < untilMinutes;
  }

  Map<String, dynamic> toJson() {
    return {
      'enabled': enabled,
      'fromMinutes': fromMinutes,
      'untilMinutes': untilMinutes,
    };
  }

  factory LunchBreak.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const LunchBreak();
    return LunchBreak(
      enabled: json['enabled'] as bool? ?? false,
      fromMinutes: (json['fromMinutes'] as num?)?.toInt() ?? 14 * 60,
      untilMinutes: (json['untilMinutes'] as num?)?.toInt() ?? 16 * 60,
    );
  }
}

class OperatingHoursConfig {
  const OperatingHoursConfig({
    required this.autoAvailabilityEnabled,
    required this.days,
    this.manualOnline = true,
    this.lunchBreak = const LunchBreak(),
  });

  final bool autoAvailabilityEnabled;
  final bool manualOnline;
  final List<DaySchedule> days;
  final LunchBreak lunchBreak;

  static OperatingHoursConfig defaults() {
    return OperatingHoursConfig(
      autoAvailabilityEnabled: true,
      manualOnline: true,
      lunchBreak: const LunchBreak(),
      days: [
        for (final day in Weekday.values)
          DaySchedule(
            day: day,
            isClosed: day == Weekday.sunday,
            openMinutes: 9 * 60,
            closeMinutes: 22 * 60 + 30,
          ),
      ],
    );
  }

  DaySchedule scheduleFor(Weekday day) {
    return days.firstWhere(
      (entry) => entry.day == day,
      orElse: () => DaySchedule(day: day, isClosed: true),
    );
  }

  bool isOpenAt(DateTime moment) {
    final schedule = scheduleFor(Weekday.fromDateTime(moment));
    final minutes = moment.hour * 60 + moment.minute;
    if (!schedule.isOpenAt(minutes)) return false;
    if (lunchBreak.covers(minutes)) return false;
    return true;
  }

  /// Effective storefront online flag for the dashboard.
  bool isEffectivelyOnline([DateTime? now]) {
    if (autoAvailabilityEnabled) {
      return isOpenAt(now ?? DateTime.now());
    }
    return manualOnline;
  }

  OperatingHoursConfig copyWith({
    bool? autoAvailabilityEnabled,
    bool? manualOnline,
    List<DaySchedule>? days,
    LunchBreak? lunchBreak,
  }) {
    return OperatingHoursConfig(
      autoAvailabilityEnabled:
          autoAvailabilityEnabled ?? this.autoAvailabilityEnabled,
      manualOnline: manualOnline ?? this.manualOnline,
      days: days ?? this.days,
      lunchBreak: lunchBreak ?? this.lunchBreak,
    );
  }

  OperatingHoursConfig withDay(DaySchedule updated) {
    return copyWith(
      days: [
        for (final day in days)
          if (day.day == updated.day) updated else day,
      ],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'autoAvailabilityEnabled': autoAvailabilityEnabled,
      'manualOnline': manualOnline,
      'days': days.map((day) => day.toJson()).toList(),
      'lunchBreak': lunchBreak.toJson(),
    };
  }

  factory OperatingHoursConfig.fromJson(Map<String, dynamic> json) {
    final defaults = OperatingHoursConfig.defaults();
    final rawDays = json['days'];
    final parsedDays = <DaySchedule>[];
    if (rawDays is List) {
      for (final entry in rawDays) {
        if (entry is Map<String, dynamic>) {
          parsedDays.add(DaySchedule.fromJson(entry));
        } else if (entry is Map) {
          parsedDays.add(
            DaySchedule.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final byDay = {for (final day in parsedDays) day.day: day};

    final rawLunch = json['lunchBreak'];
    Map<String, dynamic>? lunchJson;
    if (rawLunch is Map<String, dynamic>) {
      lunchJson = rawLunch;
    } else if (rawLunch is Map) {
      lunchJson = Map<String, dynamic>.from(rawLunch);
    }

    return OperatingHoursConfig(
      autoAvailabilityEnabled: json['autoAvailabilityEnabled'] as bool? ?? true,
      manualOnline: json['manualOnline'] as bool? ?? true,
      lunchBreak: LunchBreak.fromJson(lunchJson),
      days: [
        for (final day in Weekday.values)
          byDay[day] ?? defaults.scheduleFor(day),
      ],
    );
  }
}
