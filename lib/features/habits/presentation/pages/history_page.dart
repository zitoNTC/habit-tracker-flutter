import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/utils/date_utils.dart' as habit_date;
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';
import 'package:habit_tracker/features/habits/presentation/providers/history_providers.dart';
import 'package:intl/intl.dart';

/// Page showing habit completion history
class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  DateTime _selectedMonth = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final startDate = habit_date.HabitDateUtils.startOfMonth(
      habit_date.HabitDateUtils.normalizeDate(_selectedMonth),
    );
    final endDate = habit_date.HabitDateUtils.normalizeDate(
      DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0),
    );

    final logsAsync = ref.watch(
      logsInRangeProvider(DateRange(startDate: startDate, endDate: endDate)),
    );
    final habitsAsync = ref.watch(habitsProvider);
    final categoryMap = ref.watch(categoryMapProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Histórico'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              setState(() {
                _selectedMonth = DateTime(
                  _selectedMonth.year,
                  _selectedMonth.month - 1,
                );
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () {
              setState(() {
                _selectedMonth = DateTime(
                  _selectedMonth.year,
                  _selectedMonth.month + 1,
                );
              });
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Month selector
          Container(
            padding: const EdgeInsets.all(16),
            child: Text(
              DateFormat('MMMM yyyy', 'pt_BR').format(_selectedMonth),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          const Divider(),

          // Calendar view
          Expanded(
            child: logsAsync.when(
              data: (logs) {
                final habits = habitsAsync.value ?? [];
                final habitsMap = {for (var h in habits) h.id: h};

                // Group logs by date
                final logsByDate = <String, List<HabitLog>>{};
                for (var log in logs) {
                  logsByDate.putIfAbsent(log.date, () => []).add(log);
                }

                // Get all dates in the month
                final lastDay = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);
                final daysInMonth = lastDay.day;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: daysInMonth,
                  itemBuilder: (context, index) {
                    final day = index + 1;
                    final date = DateTime(_selectedMonth.year, _selectedMonth.month, day);
                    final normalizedDate = habit_date.HabitDateUtils.normalizeDate(date);
                    final dayLogs = logsByDate[normalizedDate] ?? [];
                    final isToday = normalizedDate == habit_date.HabitDateUtils.today();

                    return Card(
                      color: isToday
                          ? Theme.of(context).colorScheme.primaryContainer
                          : null,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  DateFormat('dd/MM', 'pt_BR').format(date),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                if (isToday) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      'Hoje',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimary,
                                          ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                Text(
                                  '${dayLogs.length} de ${habits.length}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            if (dayLogs.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: dayLogs.map((log) {
                                  final habit = habitsMap[log.habitId];
                                  if (habit == null) return const SizedBox.shrink();
                                  final categoryColor = habit.categoryId != null
                                      ? categoryMap[habit.categoryId!]?.colorValue
                                      : null;

                                  return Chip(
                                    label: Text(
                                      habit.name +
                                          (log.value != null
                                              ? ' (${log.value!.toStringAsFixed(1)})'
                                              : ''),
                                    ),
                                    avatar: const Icon(
                                      Icons.check_circle,
                                      size: 18,
                                    ),
                                    backgroundColor:
                                        categoryColor != null ? Color(categoryColor) : null,
                                    labelStyle: categoryColor != null
                                        ? TextStyle(
                                            color: ThemeData.estimateBrightnessForColor(
                                                      Color(categoryColor),
                                                    ) ==
                                                    Brightness.dark
                                                ? Colors.white
                                                : Colors.black,
                                          )
                                        : null,
                                  );
                                }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 48, color: Colors.red),
                    SizedBox(height: 16),
                    Text('Erro ao carregar histórico'),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
