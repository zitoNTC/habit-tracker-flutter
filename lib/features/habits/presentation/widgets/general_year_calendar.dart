import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/utils/date_utils.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';

/// Calendar that aggregates all habits and highlights any practiced day.
/// It always shows dates (ignores the values/dates toggle).
class GeneralYearCalendar extends ConsumerWidget {
  const GeneralYearCalendar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(selectedYearProvider);
    final logsAsync = ref.watch(generalYearLogsProvider);
    final habitsAsync = ref.watch(habitsProvider);
    final categoryMap = ref.watch(categoryMapProvider);

    if (habitsAsync.isLoading || logsAsync.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (habitsAsync.hasError || logsAsync.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Erro ao carregar dados'),
          ],
        ),
      );
    }

    final habits = habitsAsync.value ?? [];
    final logs = logsAsync.value ?? [];
    final habitMap = {for (final h in habits) h.id: h};

    // Map date -> list of logs (any habit)
    final Map<String, List<HabitLog>> logsByDate = {};
    for (final log in logs) {
      logsByDate.putIfAbsent(log.date, () => []).add(log);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 12,
      itemBuilder: (context, index) {
        final month = index + 1;
        return _MonthCard(
          year: year,
          month: month,
          logsByDate: logsByDate,
          habitMap: habitMap,
          categoryMap: categoryMap,
        );
      },
    );
  }
}

class _MonthCard extends ConsumerWidget {
  final int year;
  final int month;
  final Map<String, List<HabitLog>> logsByDate;
  final Map<String, Habit> habitMap;
  final Map<String, HabitCategory> categoryMap;

  const _MonthCard({
    required this.year,
    required this.month,
    required this.logsByDate,
    required this.habitMap,
    required this.categoryMap,
  });

  static const List<String> _monthNames = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static const List<String> _weekDays = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstDayOfMonth = DateTime(year, month, 1);
    final lastDayOfMonth = DateTime(year, month + 1, 0);
    final daysInMonth = lastDayOfMonth.day;
    final startWeekday = firstDayOfMonth.weekday % 7; // Sunday = 0
    final today = HabitDateUtils.today();

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      color: Colors.black,
      surfaceTintColor: Colors.black,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _monthNames[month - 1],
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: _weekDays
                  .map(
                    (day) => Expanded(
                      child: Center(
                        child: Text(
                          day,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 8),
            _buildCalendarGrid(
              context,
              daysInMonth,
              startWeekday,
              today,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    int daysInMonth,
    int startWeekday,
    String today,
  ) {
    final List<Widget> rows = [];
    int day = 1;
    final totalCells = startWeekday + daysInMonth;
    final numRows = (totalCells / 7).ceil();

    for (int row = 0; row < numRows; row++) {
      final List<Widget> cells = [];

      for (int col = 0; col < 7; col++) {
        final cellIndex = row * 7 + col;

        if (cellIndex < startWeekday || day > daysInMonth) {
          cells.add(const Expanded(child: SizedBox(height: 36)));
        } else {
          final date = DateTime(year, month, day);
          final normalizedDate = HabitDateUtils.normalizeDate(date);
          final dayLogs = logsByDate[normalizedDate] ?? [];
          final hasAnyLog = dayLogs.isNotEmpty;
          final isToday = normalizedDate == today;

          cells.add(
            Expanded(
              child: _DayCell(
                day: day,
                normalizedDate: normalizedDate,
                isToday: isToday,
                hasAnyLog: hasAnyLog,
                dayLogs: dayLogs,
                habitMap: habitMap,
                categoryMap: categoryMap,
              ),
            ),
          );
          day++;
        }
      }

      rows.add(Row(children: cells));
    }

    return Column(children: rows);
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final String normalizedDate;
  final bool isToday;
  final bool hasAnyLog;
  final List<HabitLog> dayLogs;
  final Map<String, Habit> habitMap;
  final Map<String, HabitCategory> categoryMap;

  const _DayCell({
    required this.day,
    required this.normalizedDate,
    required this.isToday,
    required this.hasAnyLog,
    required this.dayLogs,
    required this.habitMap,
    required this.categoryMap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: hasAnyLog ? () => _showLogsBottomSheet(context) : null,
      child: Container(
        height: 36,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: hasAnyLog ? Colors.white : null,
          borderRadius: BorderRadius.circular(8),
          border: isToday
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: Center(
          child: Text(
            day.toString(),
            style: TextStyle(
              color: hasAnyLog
                  ? Colors.black
                  : Theme.of(context).colorScheme.onSurface,
              fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
  }

  void _showLogsBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        final Map<String, List<HabitLog>> grouped = {};
        for (final log in dayLogs) {
          final habit = habitMap[log.habitId];
          final categoryName = habit != null && habit.categoryId != null
              ? (categoryMap[habit.categoryId!]?.name ?? 'Sem categoria')
              : 'Sem categoria';
          grouped.putIfAbsent(categoryName, () => []).add(log);
        }

        final sortedCategories = grouped.keys.toList()..sort();

        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text(
                  _formatDate(normalizedDate),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: sortedCategories.length,
                  itemBuilder: (context, index) {
                    final categoryName = sortedCategories[index];
                    final logs = grouped[categoryName]!;
                    return _CategorySection(
                      categoryName: categoryName,
                      logs: logs,
                      habitMap: habitMap,
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatDate(String normalizedDate) {
    final parts = normalizedDate.split('-');
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }
}

class _CategorySection extends StatelessWidget {
  final String categoryName;
  final List<HabitLog> logs;
  final Map<String, Habit> habitMap;

  const _CategorySection({
    required this.categoryName,
    required this.logs,
    required this.habitMap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            categoryName,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          ...logs.map((log) {
            final habit = habitMap[log.habitId];
            final habitName = habit?.name ?? 'Hábito removido';
            final valueText = _formatValue(habit, log);
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.check, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      habitName,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  if (valueText != null)
                    Text(
                      valueText,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  String? _formatValue(Habit? habit, HabitLog log) {
    if (habit == null) return null;
    if (habit.type == HabitType.boolean) {
      return '${log.value?.toInt() ?? 0}/${habit.checkboxCount}';
    }
    final value = log.value;
    if (value == null) return null;
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
  }
}
