abstract final class ProfileDateUtils {
  static DateTime? parseDateOfBirth(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    return DateTime(parsed.year, parsed.month, parsed.day);
  }

  static String toApiDateOfBirth(DateTime date) {
    return DateTime.utc(date.year, date.month, date.day).toIso8601String();
  }
}
