import 'services_models.dart';

/// Booking times inside the provider's opening hours, every two hours. Times
/// that have already passed today are not offered.
List<ServiceTimeSlot> serviceTimeSlots({
  required DateTime date,
  String? opensAt,
  String? closesAt,
  DateTime? now,
}) {
  final open = _minutes(opensAt) ?? 10 * 60;
  var close = _minutes(closesAt) ?? 20 * 60;
  // Closing at or after midnight.
  if (close <= open) close = 24 * 60;
  final current = now ?? DateTime.now();

  return [
    for (var minutes = open; minutes < close; minutes += 120)
      ServiceTimeSlot(
        label: _label(minutes),
        isAvailable: DateTime(
          date.year,
          date.month,
          date.day,
          0,
          minutes,
        ).isAfter(current),
      ),
  ];
}

/// Reads "09:00" or "09:00:00" as minutes after midnight.
int? _minutes(String? value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value?.trim() ?? '');
  if (match == null) return null;
  return int.parse(match[1]!) * 60 + int.parse(match[2]!);
}

String _label(int minutes) {
  final hour = minutes ~/ 60;
  final minute = (minutes % 60).toString().padLeft(2, '0');
  return '${hour % 12 == 0 ? 12 : hour % 12}:$minute ${hour < 12 ? 'AM' : 'PM'}';
}
