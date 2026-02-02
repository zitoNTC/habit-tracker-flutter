import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:habit_tracker/features/habits/data/repositories/habit_repository.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';

/// Handles export/import of all app data (habits, categories, logs)
class BackupService {
  BackupService(this._repository, this._ref);

  final HabitRepository _repository;
  final Ref _ref;

  /// Builds a backup payload and lets the user choose where to save it.
  /// Returns the saved file path or null if cancelled.
  Future<String?> exportBackup() async {
    final payload = await _buildPayload();
    final jsonString = jsonEncode(payload.toJson());
    final bytes = utf8.encode(jsonString);

    final defaultName = 'habit_backup_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.json';
    // Android: attempt to save directly into the public Downloads folder
    if (!kIsWeb && Platform.isAndroid) {
      final downloadsDir = Directory('/storage/emulated/0/Download');
      final targetDir = await downloadsDir.exists()
          ? downloadsDir
          : (await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory());
      final path = p.join(targetDir.path, defaultName);
      final file = File(path);
      await file.writeAsBytes(bytes);
      return path;
    }

    // iOS/desktop/web: let user pick location, providing bytes to satisfy platforms
    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: 'Salvar backup',
      fileName: defaultName,
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );

    // For iOS, saveFile may return null if user cancels; otherwise path is provided by the picker
    return savePath;
  }

  /// Prompts the user to pick a backup file and imports it, overwriting current data.
  /// Returns the imported file path or null if cancelled.
  Future<String?> importBackup() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Escolher backup',
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: true,
    );

    final file = result?.files.single;
    final path = file?.path;
    if (file == null || path == null) return null;

    final raw = file.bytes ?? await File(path).readAsBytes();
    final decoded = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
    final payload = BackupPayload.fromJson(decoded);

    await _repository.replaceAllData(
      categories: payload.categories,
      habits: payload.habits,
      logs: payload.logs,
    );

    _invalidateAll();
    return path;
  }

  Future<BackupPayload> _buildPayload() async {
    final habits = await _repository.getAllHabits();
    final categories = await _repository.getAllCategories();
    final logs = await _repository.getAllLogs();
    return BackupPayload(
      version: '1',
      exportedAt: DateTime.now(),
      categories: categories,
      habits: habits,
      logs: logs,
    );
  }

  void _invalidateAll() {
    _ref.invalidate(habitsProvider);
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(habitsWithStatusProvider);
    _ref.invalidate(todayLogsProvider);
    _ref.invalidate(selectedHabitLogsProvider);
    _ref.invalidate(generalYearLogsProvider);
  }
}

/// Serializable backup payload
class BackupPayload {
  final String version;
  final DateTime exportedAt;
  final List<HabitCategory> categories;
  final List<Habit> habits;
  final List<HabitLog> logs;

  BackupPayload({
    required this.version,
    required this.exportedAt,
    required this.categories,
    required this.habits,
    required this.logs,
  });

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'exportedAt': exportedAt.toIso8601String(),
      'categories': categories.map(_categoryToMap).toList(),
      'habits': habits.map(_habitToMap).toList(),
      'logs': logs.map(_logToMap).toList(),
    };
  }

  factory BackupPayload.fromJson(Map<String, dynamic> json) {
    final categories = (json['categories'] as List<dynamic>? ?? [])
        .map((item) => _categoryFromMap(item as Map<String, dynamic>))
        .toList();
    final habits = (json['habits'] as List<dynamic>? ?? [])
        .map((item) => _habitFromMap(item as Map<String, dynamic>))
        .toList();
    final logs = (json['logs'] as List<dynamic>? ?? [])
        .map((item) => _logFromMap(item as Map<String, dynamic>))
        .toList();

    return BackupPayload(
      version: json['version']?.toString() ?? '1',
      exportedAt: DateTime.tryParse(json['exportedAt']?.toString() ?? '') ??
          DateTime.now(),
      categories: categories,
      habits: habits,
      logs: logs,
    );
  }
}

Map<String, dynamic> _categoryToMap(HabitCategory category) {
  return {
    'id': category.id,
    'name': category.name,
    'colorValue': category.colorValue,
    'createdAt': category.createdAt.toIso8601String(),
    'updatedAt': category.updatedAt.toIso8601String(),
  };
}

HabitCategory _categoryFromMap(Map<String, dynamic> map) {
  return HabitCategory(
    id: map['id'] as String,
    name: map['name'] as String,
    colorValue: map['colorValue'] as int,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );
}

Map<String, dynamic> _habitToMap(Habit habit) {
  return {
    'id': habit.id,
    'name': habit.name,
    'type': habit.type == HabitType.boolean ? 'boolean' : 'numeric',
    'checkboxCount': habit.checkboxCount,
    'categoryId': habit.categoryId,
    'createdAt': habit.createdAt.toIso8601String(),
    'updatedAt': habit.updatedAt.toIso8601String(),
  };
}

Habit _habitFromMap(Map<String, dynamic> map) {
  return Habit(
    id: map['id'] as String,
    name: map['name'] as String,
    type: (map['type'] as String) == 'boolean'
        ? HabitType.boolean
        : HabitType.numeric,
    checkboxCount: map['checkboxCount'] as int,
    categoryId: map['categoryId'] as String?,
    createdAt: DateTime.parse(map['createdAt'] as String),
    updatedAt: DateTime.parse(map['updatedAt'] as String),
  );
}

Map<String, dynamic> _logToMap(HabitLog log) {
  return {
    'id': log.id,
    'habitId': log.habitId,
    'date': log.date,
    'value': log.value,
    'createdAt': log.createdAt.toIso8601String(),
  };
}

HabitLog _logFromMap(Map<String, dynamic> map) {
  return HabitLog(
    id: map['id'] as String,
    habitId: map['habitId'] as String,
    date: map['date'] as String,
    value: (map['value'] as num?)?.toDouble(),
    createdAt: DateTime.parse(map['createdAt'] as String),
  );
}
