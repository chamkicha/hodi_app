/// UI policy only. The API always rechecks the authenticated user's rights.
class EventSendPolicy {
  static bool flag(dynamic value) =>
      value == true || value == 1 || value == '1' ||
      value?.toString().toLowerCase() == 'true';

  static bool isActiveAdmin(Map<String, dynamic> user) =>
      flag(user['is_admin']) && flag(user['is_active']) &&
      !flag(user['is_blocked']) && !flag(user['is_deleted']);

  static DateTime? eventDay(String raw) {
    final text = raw.trim();
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:$|[T ])').firstMatch(text);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final result = DateTime.utc(year, month, day);
    if (result.year != year || result.month != month || result.day != day) return null;
    return result;
  }

  static String? rejection({
    required String rawDate,
    required bool isAdmin,
    required int? eventType,
    DateTime? now,
  }) {
    if (eventType == 5) return null; // Thank You cards
    final day = eventDay(rawDate);
    if (day == null) return 'Event date is missing or invalid.';
    final tz = (now ?? DateTime.now()).toUtc().add(const Duration(hours: 3));
    final today = DateTime.utc(tz.year, tz.month, tz.day);
    if (day.isBefore(today) && !isAdmin) {
      return 'Event date has passed. Only administrators can send or generate cards.';
    }
    return null;
  }
}
