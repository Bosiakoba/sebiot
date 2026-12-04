import 'constants.dart';

/// All time display in one place. Times are stored in UTC and shown in
/// Africa/Accra ([kDisplayOffset]).
abstract final class AppTime {
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  /// Converts a UTC instant to local display time (kept as a UTC-flagged
  /// DateTime so the fields read as Accra wall-clock values on any device).
  static DateTime toDisplay(DateTime utc) => utc.toUtc().add(kDisplayOffset);

  /// Converts an Accra wall-clock value back to UTC.
  static DateTime fromDisplay(DateTime local) => DateTime.utc(
    local.year,
    local.month,
    local.day,
    local.hour,
    local.minute,
    local.second,
  ).subtract(kDisplayOffset);

  static String _two(int n) => n.toString().padLeft(2, '0');

  /// "4 Dec 2026, 14:05"
  static String dateTime(DateTime utc) => '${date(utc)}, ${time(utc)}';

  /// "4 Dec 2026"
  static String date(DateTime utc) {
    final d = toDisplay(utc);
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// "Fri 4 Dec"
  static String weekdayDate(DateTime utc) {
    final d = toDisplay(utc);
    return '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]}';
  }

  /// "4 Dec"
  static String dayMonth(DateTime utc) {
    final d = toDisplay(utc);
    return '${d.day} ${_months[d.month - 1]}';
  }

  /// "Fri"
  static String weekdayShort(DateTime utc) =>
      _weekdays[toDisplay(utc).weekday - 1];

  /// "14:05"
  static String time(DateTime utc) {
    final d = toDisplay(utc);
    return '${_two(d.hour)}:${_two(d.minute)}';
  }

  /// "14:05" from hour and minute.
  static String hourMinute(int hour, int minute) =>
      '${_two(hour)}:${_two(minute)}';

  /// "just now", "45 s ago", "12 min ago", "3 h ago", "2 d ago".
  static String age(Duration age) {
    final a = age.isNegative ? Duration.zero : age;
    if (a < const Duration(seconds: 10)) return 'just now';
    if (a < const Duration(minutes: 1)) return '${a.inSeconds} s ago';
    if (a < const Duration(hours: 1)) return '${a.inMinutes} min ago';
    if (a < const Duration(days: 1)) return '${a.inHours} h ago';
    return '${a.inDays} d ago';
  }

  /// "45 s", "12 min", "1 h 20 min", "2 d 3 h".
  static String duration(Duration value) {
    final d = value.isNegative ? Duration.zero : value;
    if (d < const Duration(minutes: 1)) return '${d.inSeconds} s';
    if (d < const Duration(hours: 1)) return '${d.inMinutes} min';
    if (d < const Duration(days: 1)) {
      final m = d.inMinutes % 60;
      return m == 0 ? '${d.inHours} h' : '${d.inHours} h $m min';
    }
    final h = d.inHours % 24;
    return h == 0 ? '${d.inDays} d' : '${d.inDays} d $h h';
  }

  /// "00:14:59" for a countdown.
  static String clock(Duration value) {
    final d = value.isNegative ? Duration.zero : value;
    return '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:'
        '${_two(d.inSeconds % 60)}';
  }

  /// First instant of the Accra calendar day holding [utc], in UTC.
  static DateTime startOfDay(DateTime utc) {
    final d = toDisplay(utc);
    return fromDisplay(DateTime.utc(d.year, d.month, d.day));
  }

  /// First instant of the Accra calendar month holding [utc], in UTC.
  static DateTime startOfMonth(DateTime utc) {
    final d = toDisplay(utc);
    return fromDisplay(DateTime.utc(d.year, d.month));
  }
}
