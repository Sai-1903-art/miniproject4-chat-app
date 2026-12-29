import 'package:intl/intl.dart';

/// Date and timestamp formatting helpers backed by `intl`.
class Formatters {
  Formatters._();

  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _weekdayFormat = DateFormat('EEE');
  static final DateFormat _monthDayFormat = DateFormat('MMM d');
  static final DateFormat _fullDateFormat = DateFormat('MMMM d, y');

  /// Formats a message timestamp such as `4:15 PM`.
  static String formatMessageTime(DateTime dateTime) {
    return _timeFormat.format(dateTime);
  }

  /// Formats a dashboard recent-chat timestamp relative to today.
  static String formatChatTimestamp(DateTime? dateTime) {
    if (dateTime == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) {
      return _timeFormat.format(dateTime);
    }
    if (diffDays == 1) {
      return 'Yesterday';
    }
    if (diffDays > 1 && diffDays < 7) {
      return _weekdayFormat.format(dateTime);
    }
    return _monthDayFormat.format(dateTime);
  }

  /// Formats a date separator banner inside the message timeline.
  static String formatDateHeader(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diffDays = today.difference(target).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return _fullDateFormat.format(dateTime);
  }

  /// Formats a user's join date on their profile screen.
  static String formatMemberSince(DateTime dateTime) {
    return _monthDayFormat.format(dateTime).isNotEmpty
        ? _fullDateFormat.format(dateTime)
        : '';
  }
}
