import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/utils/date_utils.dart';
import 'package:habit_tracker/features/habits/data/repositories/habit_repository.dart';
import 'package:habit_tracker/features/habits/data/backup/backup_service.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';

/// Display mode for calendar cells
enum CalendarDisplayMode {
  /// Show day numbers
  dates,
  /// Show values (checkbox count or numeric value)
  showValues,
}

/// Special filter id used to represent the general calendar view
const generalCalendarId = '__general_calendar__';

/// Provider for calendar display mode
final calendarDisplayModeProvider = StateProvider<CalendarDisplayMode>((ref) {
  return CalendarDisplayMode.dates;
});

/// Provider for HabitRepository singleton
final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  return HabitRepository();
});

/// Provider for selected year
final selectedYearProvider = StateProvider<int>((ref) {
  return DateTime.now().year;
});

/// Provider for selected habit ID
final selectedHabitIdProvider = StateProvider<String?>((ref) {
  return generalCalendarId;
});

/// Provider for the selected habit object
final selectedHabitProvider = Provider<Habit?>((ref) {
  final selectedId = ref.watch(selectedHabitIdProvider);
  if (selectedId == null || selectedId == generalCalendarId) return null;
  
  final habitsAsync = ref.watch(habitsProvider);
  final habits = habitsAsync.value ?? [];
  
  try {
    return habits.firstWhere((h) => h.id == selectedId);
  } catch (_) {
    return null;
  }
});

/// Provider for logs of the selected habit for the selected year
final selectedHabitLogsProvider = FutureProvider<List<HabitLog>>((ref) async {
  final selectedId = ref.watch(selectedHabitIdProvider);
  final year = ref.watch(selectedYearProvider);
  
  if (selectedId == null || selectedId == generalCalendarId) return [];
  
  final repository = ref.watch(habitRepositoryProvider);
  final startDate = '$year-01-01';
  final endDate = '$year-12-31';
  
  final allLogs = await repository.getLogsInRange(startDate, endDate);
  return allLogs.where((log) => log.habitId == selectedId).toList();
});

/// Provider for all logs in the selected year (used by the general calendar)
final generalYearLogsProvider = FutureProvider<List<HabitLog>>((ref) async {
  final year = ref.watch(selectedYearProvider);
  final repository = ref.watch(habitRepositoryProvider);
  final startDate = '$year-01-01';
  final endDate = '$year-12-31';
  return repository.getLogsInRange(startDate, endDate);
});

/// Provider for all habits
/// Automatically refreshes when habits are modified
final habitsProvider = FutureProvider<List<Habit>>((ref) async {
  final repository = ref.watch(habitRepositoryProvider);
  return repository.getAllHabits();
});

/// Provider for all categories
final categoriesProvider = FutureProvider<List<HabitCategory>>((ref) async {
  final repository = ref.watch(habitRepositoryProvider);
  return repository.getAllCategories();
});

/// Map of categoryId -> category for quick lookup
final categoryMapProvider = Provider<Map<String, HabitCategory>>((ref) {
  final categories = ref.watch(categoriesProvider).value ?? [];
  return {for (final c in categories) c.id: c};
});

/// Provider for today's date (normalized)
final todayProvider = Provider<String>((ref) {
  return HabitDateUtils.today();
});

/// Provider for logs of today
final todayLogsProvider = FutureProvider<List<HabitLog>>((ref) async {
  final repository = ref.watch(habitRepositoryProvider);
  final today = ref.watch(todayProvider);
  return repository.getLogsByDate(today);
});

/// Provider that combines habits with their completion status for today
final habitsWithStatusProvider = FutureProvider<List<HabitWithStatus>>((ref) async {
  final habitsAsync = ref.watch(habitsProvider);
  final logsAsync = ref.watch(todayLogsProvider);

  final habits = habitsAsync.value ?? [];
  final logs = logsAsync.value ?? [];

  // Create a map of habitId -> log for quick lookup
  final logsMap = {for (var log in logs) log.habitId: log};

  return habits.map((habit) {
    final log = logsMap[habit.id];
    return HabitWithStatus(
      habit: habit,
      isCompleted: log != null,
      log: log,
    );
  }).toList();
});

/// Model combining a habit with its completion status for a specific day
class HabitWithStatus {
  final Habit habit;
  final bool isCompleted;
  final HabitLog? log;

  HabitWithStatus({
    required this.habit,
    required this.isCompleted,
    this.log,
  });
}

/// Provider for habit operations (create, update, delete)
final habitOperationsProvider = Provider<HabitOperations>((ref) {
  final repository = ref.watch(habitRepositoryProvider);
  return HabitOperations(repository, ref);
});

/// Provider for category operations
final categoryOperationsProvider = Provider<CategoryOperations>((ref) {
  final repository = ref.watch(habitRepositoryProvider);
  return CategoryOperations(repository, ref);
});

/// Provider for backup service (export/import)
final backupServiceProvider = Provider<BackupService>((ref) {
  final repository = ref.watch(habitRepositoryProvider);
  return BackupService(repository, ref);
});

/// Class for performing habit operations
/// Automatically invalidates relevant providers after mutations
class HabitOperations {
  final HabitRepository _repository;
  final Ref _ref;

  HabitOperations(this._repository, this._ref);

  /// Creates a new habit
  Future<void> createHabit(Habit habit) async {
    await _repository.createHabit(habit);
    _ref.invalidate(habitsProvider);
    _ref.invalidate(habitsWithStatusProvider);
  }

  /// Updates an existing habit
  Future<void> updateHabit(Habit habit) async {
    await _repository.updateHabit(habit);
    _ref.invalidate(habitsProvider);
    _ref.invalidate(habitsWithStatusProvider);
  }

  /// Deletes a habit
  Future<void> deleteHabit(String habitId) async {
    // Clear selection if deleting the selected habit
    final selectedId = _ref.read(selectedHabitIdProvider);
    if (selectedId == habitId) {
      _ref.read(selectedHabitIdProvider.notifier).state = null;
    }
    
    await _repository.deleteHabit(habitId);
    _ref.invalidate(habitsProvider);
    _ref.invalidate(habitsWithStatusProvider);
    _ref.invalidate(todayLogsProvider);
    _ref.invalidate(selectedHabitLogsProvider);
    _ref.invalidate(generalYearLogsProvider);
  }

  /// Updates checkbox count for a boolean habit on a specific date
  /// value represents how many checkboxes are marked (0 to checkboxCount)
  Future<void> updateBooleanHabitValue(
    String habitId,
    String normalizedDate,
    int checkedCount,
  ) async {
    if (checkedCount <= 0) {
      // Delete log if no checkboxes are checked
      final existingLog = await _repository.getLog(habitId, normalizedDate);
      if (existingLog != null) {
        await _repository.deleteLog(existingLog.id);
      }
    } else {
      // Create or update log with checked count
      final log = HabitLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        habitId: habitId,
        date: normalizedDate,
        value: checkedCount.toDouble(),
        createdAt: DateTime.now(),
      );
      await _repository.upsertLog(log);
    }

    _invalidateAll();
  }

  /// Updates numeric value for a numeric habit on a specific date
  Future<void> updateNumericHabitValue(
    String habitId,
    String normalizedDate,
    double? value,
  ) async {
    if (value == null || value <= 0) {
      // Delete log if value is null or zero
      final existingLog = await _repository.getLog(habitId, normalizedDate);
      if (existingLog != null) {
        await _repository.deleteLog(existingLog.id);
      }
    } else {
      // Create or update log with numeric value
      final log = HabitLog(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        habitId: habitId,
        date: normalizedDate,
        value: value,
        createdAt: DateTime.now(),
      );
      await _repository.upsertLog(log);
    }

    _invalidateAll();
  }

  void _invalidateAll() {
    _ref.invalidate(todayLogsProvider);
    _ref.invalidate(habitsWithStatusProvider);
    _ref.invalidate(selectedHabitLogsProvider);
    _ref.invalidate(generalYearLogsProvider);
  }
}

/// Category CRUD operations
class CategoryOperations {
  final HabitRepository _repository;
  final Ref _ref;

  CategoryOperations(this._repository, this._ref);

  Future<void> createCategory(HabitCategory category) async {
    await _repository.createCategory(category);
    _ref.invalidate(categoriesProvider);
  }

  Future<void> deleteCategory(String categoryId) async {
    await _repository.deleteCategory(categoryId);
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(habitsProvider);
    _ref.invalidate(habitsWithStatusProvider);
    _ref.invalidate(selectedHabitLogsProvider);
  }
}
