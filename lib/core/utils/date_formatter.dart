import 'package:intl/intl.dart';

/// Date and time display helpers.
class DateFormatter {
  const DateFormatter._();

  static final DateFormat _shortDate = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _dayMonth = DateFormat('dd MMM');
  static final DateFormat _timeOnly = DateFormat('hh:mm a');

  static String shortDate(DateTime date) => _shortDate.format(date);
  static String dateTime(DateTime date) => _dateTime.format(date);
  static String dayMonth(DateTime date) => _dayMonth.format(date);

  static String relativeDateTime(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return 'Today, ${_timeOnly.format(date)}';
    }
    if (diffDays == 1) {
      return 'Yesterday, ${_timeOnly.format(date)}';
    }
    return _dateTime.format(date);
  }
}
