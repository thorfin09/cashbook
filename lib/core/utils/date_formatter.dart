import 'package:intl/intl.dart';

/// Clean, consistent date & time formatting utilities.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _shortDateFormat = DateFormat('d MMM yyyy');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy');
  static final DateFormat _dayMonthFormat = DateFormat('d MMM');
  static final DateFormat _fullDateTimeFormat = DateFormat('d MMM yyyy, h:mm a');
  static final DateFormat _weekdayFormat = DateFormat('EEE');
  static final DateFormat _shortMonthFormat = DateFormat('MMM');

  static String time(DateTime dt) => _timeFormat.format(dt);

  static String shortDate(DateTime dt) => _shortDateFormat.format(dt);

  static String monthYear(DateTime dt) => _monthYearFormat.format(dt);

  static String dayMonth(DateTime dt) => _dayMonthFormat.format(dt);

  static String fullDateTime(DateTime dt) => _fullDateTimeFormat.format(dt);

  static String weekday(DateTime dt) => _weekdayFormat.format(dt);

  static String shortMonth(DateTime dt) => _shortMonthFormat.format(dt);

  static String groupHeader(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (target.year == today.year) {
      return DateFormat('EEE, d MMM').format(target);
    }
    return DateFormat('EEE, d MMM yyyy').format(target);
  }

  static DateTime dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
