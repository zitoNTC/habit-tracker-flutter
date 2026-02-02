import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/utils/date_utils.dart' as habit_date;
import 'package:habit_tracker/features/habits/data/repositories/habit_repository.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';

/// Provider for habit repository
final historyRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository();
});

/// Provider for logs in a date range
/// Takes startDate and endDate as parameters
final logsInRangeProvider = FutureProvider.family<List<HabitLog>, DateRange>(
  (ref, range) async {
    final repository = ref.watch(historyRepositoryProvider);
    return repository.getLogsInRange(range.startDate, range.endDate);
  },
);

/// Provider for all logs (no date filter)
final allLogsProvider = FutureProvider<List<HabitLog>>((ref) async {
  final repository = ref.watch(historyRepositoryProvider);
  // Get logs for a wide range (last 2 years to future 1 year)
  final now = DateTime.now();
  final startDate = DateTime(now.year - 2, 1, 1);
  final endDate = DateTime(now.year + 1, 12, 31);
  
  return repository.getLogsInRange(
    habit_date.HabitDateUtils.normalizeDate(startDate),
    habit_date.HabitDateUtils.normalizeDate(endDate),
  );
});

/// Model for date range queries
class DateRange {
  final String startDate;
  final String endDate;

  DateRange({
    required this.startDate,
    required this.endDate,
  });
}
