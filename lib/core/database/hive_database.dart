import 'package:hive_flutter/hive_flutter.dart';
import 'package:habit_tracker/features/habits/data/models/habit_entity.dart';
import 'package:habit_tracker/features/habits/data/models/habit_category_entity.dart';
import 'package:habit_tracker/features/habits/data/models/habit_log_entity.dart';

/// Singleton class for managing Hive database instance
/// Handles initialization and provides access to the database boxes
class HiveDatabase {
  static const String habitsBoxName = 'habits';
  static const String habitLogsBoxName = 'habit_logs';
  static const String categoriesBoxName = 'categories';

  static Box<HabitEntity>? _habitsBox;
  static Box<HabitLogEntity>? _habitLogsBox;
  static Box<HabitCategoryEntity>? _categoriesBox;

  /// Initializes Hive and opens all boxes
  /// Should be called once at app startup
  static Future<void> initialize() async {
    await Hive.initFlutter();

    // Register adapters
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(HabitEntityAdapter());
    }
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(HabitLogEntityAdapter());
    }
    if (!Hive.isAdapterRegistered(2)) {
      Hive.registerAdapter(HabitCategoryEntityAdapter());
    }

    // Open boxes
    _habitsBox = await Hive.openBox<HabitEntity>(habitsBoxName);
    _habitLogsBox = await Hive.openBox<HabitLogEntity>(habitLogsBoxName);
    _categoriesBox = await Hive.openBox<HabitCategoryEntity>(categoriesBoxName);
  }

  /// Returns the habits box
  static Box<HabitEntity> get habitsBox {
    if (_habitsBox == null) {
      throw Exception('Hive not initialized. Call initialize() first.');
    }
    return _habitsBox!;
  }

  /// Returns the habit logs box
  static Box<HabitLogEntity> get habitLogsBox {
    if (_habitLogsBox == null) {
      throw Exception('Hive not initialized. Call initialize() first.');
    }
    return _habitLogsBox!;
  }

  /// Returns the categories box
  static Box<HabitCategoryEntity> get categoriesBox {
    if (_categoriesBox == null) {
      throw Exception('Hive not initialized. Call initialize() first.');
    }
    return _categoriesBox!;
  }

  /// Closes all boxes
  static Future<void> close() async {
    await _habitsBox?.close();
    await _habitLogsBox?.close();
    await _categoriesBox?.close();
    _habitsBox = null;
    _habitLogsBox = null;
    _categoriesBox = null;
  }

  /// Clears all data from all boxes
  static Future<void> clearAll() async {
    await _habitsBox?.clear();
    await _habitLogsBox?.clear();
    await _categoriesBox?.clear();
  }
}
