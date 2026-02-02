import 'package:intl/intl.dart';

/// Utility class for date operations
/// Uses normalized date format (yyyy-MM-dd) for consistent daily tracking
class HabitDateUtils {
  /// Returns today's date as a normalized string (yyyy-MM-dd)
  static String today() {
    return normalizeDate(DateTime.now());
  }

  /// Normalizes a DateTime to yyyy-MM-dd format
  /// This ensures consistent daily tracking regardless of time
  static String normalizeDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  /// Parses a normalized date string back to DateTime
  /// Returns DateTime at midnight (00:00:00)
  static DateTime parseNormalizedDate(String dateString) {
    return DateFormat('yyyy-MM-dd').parse(dateString);
  }

  /// Returns a DateTime for the given normalized date string
  /// Useful for date comparisons and calendar operations
  static DateTime dateFromNormalized(String dateString) {
    return parseNormalizedDate(dateString);
  }

  /// Gets the start of the week (Monday) for a given date
  static String startOfWeek(String normalizedDate) {
    final date = parseNormalizedDate(normalizedDate);
    final weekday = date.weekday;
    final daysToSubtract = weekday - 1; // Monday is 1
    final monday = date.subtract(Duration(days: daysToSubtract));
    return normalizeDate(monday);
  }

  /// Gets the start of the month for a given date
  static String startOfMonth(String normalizedDate) {
    final date = parseNormalizedDate(normalizedDate);
    final firstDay = DateTime(date.year, date.month, 1);
    return normalizeDate(firstDay);
  }
}
