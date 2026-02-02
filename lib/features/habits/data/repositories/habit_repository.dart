import 'package:habit_tracker/core/database/hive_database.dart';
import 'package:habit_tracker/features/habits/data/models/habit_category_entity.dart';
import 'package:habit_tracker/features/habits/data/models/habit_entity.dart';
import 'package:habit_tracker/features/habits/data/models/habit_log_entity.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';

/// Repository for managing habits and habit logs
/// Handles all database operations using Hive
class HabitRepository {
  // ========== Habit Operations ==========

  /// Gets all habits
  Future<List<Habit>> getAllHabits() async {
    final box = HiveDatabase.habitsBox;
    return box.values.map((e) => e.toDomain()).toList();
  }

  /// Gets a habit by ID
  Future<Habit?> getHabitById(String id) async {
    final box = HiveDatabase.habitsBox;
    final entity = box.values.cast<HabitEntity?>().firstWhere(
          (e) => e?.habitId == id,
          orElse: () => null,
        );
    return entity?.toDomain();
  }

  /// Creates a new habit
  Future<void> createHabit(Habit habit) async {
    final box = HiveDatabase.habitsBox;
    final entity = HabitEntity.fromDomain(habit);
    await box.put(habit.id, entity);
  }

  /// Updates an existing habit
  Future<void> updateHabit(Habit habit) async {
    final box = HiveDatabase.habitsBox;
    final existing = box.get(habit.id);

    if (existing != null) {
      existing
        ..name = habit.name
        ..type = habit.type == HabitType.boolean ? 0 : 1
        ..checkboxCount = habit.checkboxCount
        ..categoryId = habit.categoryId
        ..updatedAt = habit.updatedAt;

      await existing.save();
    }
  }

  /// Deletes a habit and all its logs
  Future<void> deleteHabit(String habitId) async {
    final habitsBox = HiveDatabase.habitsBox;
    final logsBox = HiveDatabase.habitLogsBox;

    // Delete all logs for this habit
    final logsToDelete = logsBox.values
        .where((e) => e.habitId == habitId)
        .map((e) => e.logId)
        .toList();
    for (var logId in logsToDelete) {
      await logsBox.delete(logId);
    }

    // Delete the habit
    await habitsBox.delete(habitId);
  }

  // ========== Category Operations ==========

  Future<List<HabitCategory>> getAllCategories() async {
    final box = HiveDatabase.categoriesBox;
    return box.values.map((e) => e.toDomain()).toList();
  }

  Future<HabitCategory?> getCategoryById(String id) async {
    final box = HiveDatabase.categoriesBox;
    final entity = box.get(id);
    return entity?.toDomain();
  }

  Future<void> createCategory(HabitCategory category) async {
    final box = HiveDatabase.categoriesBox;
    final entity = HabitCategoryEntity.fromDomain(category);
    await box.put(category.id, entity);
  }

  Future<void> deleteCategory(String categoryId) async {
    final habitsBox = HiveDatabase.habitsBox;
    final categoriesBox = HiveDatabase.categoriesBox;

    // Remove category assignment from habits
    final now = DateTime.now();
    for (final habit in habitsBox.values.where((h) => h.categoryId == categoryId)) {
      habit
        ..categoryId = null
        ..updatedAt = now;
      await habit.save();
    }

    // Delete category
    await categoriesBox.delete(categoryId);
  }

  // ========== HabitLog Operations ==========

  /// Gets all logs for a specific habit
  Future<List<HabitLog>> getLogsByHabitId(String habitId) async {
    final box = HiveDatabase.habitLogsBox;
    return box.values
        .where((e) => e.habitId == habitId)
        .map((e) => e.toDomain())
        .toList();
  }

  /// Gets logs for a specific date
  Future<List<HabitLog>> getLogsByDate(String normalizedDate) async {
    final box = HiveDatabase.habitLogsBox;
    return box.values
        .where((e) => e.date == normalizedDate)
        .map((e) => e.toDomain())
        .toList();
  }

  /// Gets a specific log (habit + date combination)
  Future<HabitLog?> getLog(String habitId, String normalizedDate) async {
    final box = HiveDatabase.habitLogsBox;
    final entity = box.values.cast<HabitLogEntity?>().firstWhere(
          (e) => e?.habitId == habitId && e?.date == normalizedDate,
          orElse: () => null,
        );
    return entity?.toDomain();
  }

  /// Creates or updates a log
  Future<void> upsertLog(HabitLog log) async {
    final box = HiveDatabase.habitLogsBox;

    // Find existing log by habitId and date
    final existing = box.values.cast<HabitLogEntity?>().firstWhere(
          (e) => e?.habitId == log.habitId && e?.date == log.date,
          orElse: () => null,
        );

    if (existing != null) {
      existing
        ..value = log.value
        ..createdAt = log.createdAt;
      await existing.save();
    } else {
      final entity = HabitLogEntity.fromDomain(log);
      await box.put(log.id, entity);
    }
  }

  /// Deletes a log
  Future<void> deleteLog(String logId) async {
    final box = HiveDatabase.habitLogsBox;

    // Find the log by logId
    final entry = box.values.cast<HabitLogEntity?>().firstWhere(
          (e) => e?.logId == logId,
          orElse: () => null,
        );

    if (entry != null) {
      await entry.delete();
    }
  }

  /// Gets logs in a date range
  Future<List<HabitLog>> getLogsInRange(
    String startDate,
    String endDate,
  ) async {
    final box = HiveDatabase.habitLogsBox;
    return box.values.where((e) {
      return e.date.compareTo(startDate) >= 0 && e.date.compareTo(endDate) <= 0;
    }).map((e) => e.toDomain()).toList();
  }

  /// Gets all logs
  Future<List<HabitLog>> getAllLogs() async {
    final box = HiveDatabase.habitLogsBox;
    return box.values.map((e) => e.toDomain()).toList();
  }

  /// Replaces all persisted data with the provided backup payload
  Future<void> replaceAllData({
    required List<HabitCategory> categories,
    required List<Habit> habits,
    required List<HabitLog> logs,
  }) async {
    // Clear all boxes
    await HiveDatabase.clearAll();

    // Insert categories
    final categoriesBox = HiveDatabase.categoriesBox;
    for (final category in categories) {
      await categoriesBox.put(
        category.id,
        HabitCategoryEntity.fromDomain(category),
      );
    }

    // Insert habits
    final habitsBox = HiveDatabase.habitsBox;
    for (final habit in habits) {
      await habitsBox.put(habit.id, HabitEntity.fromDomain(habit));
    }

    // Insert logs
    final logsBox = HiveDatabase.habitLogsBox;
    for (final log in logs) {
      await logsBox.put(log.id, HabitLogEntity.fromDomain(log));
    }
  }
}
