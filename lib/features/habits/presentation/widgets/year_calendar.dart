import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/utils/date_utils.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_log.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';

/// Widget that displays a full year calendar for a habit
class YearCalendar extends ConsumerWidget {
  const YearCalendar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final year = ref.watch(selectedYearProvider);
    final logsAsync = ref.watch(selectedHabitLogsProvider);
    final habit = ref.watch(selectedHabitProvider);
    final categoryMap = ref.watch(categoryMapProvider);
    final categoryColor = habit?.categoryId != null
        ? categoryMap[habit!.categoryId!]?.colorValue
        : null;

    if (habit == null) {
      return const Center(child: Text('Selecione um hábito'));
    }

    return logsAsync.when(
      data: (logs) {
        // Create a map of date -> log for quick lookup
        final logsMap = {for (var log in logs) log.date: log};

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 12,
          itemBuilder: (context, index) {
            final month = index + 1;
            return MonthCalendarCard(
              year: year,
              month: month,
              habit: habit,
              categoryColor: categoryColor != null ? Color(categoryColor) : null,
              logsMap: logsMap,
            );
          },
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Erro ao carregar dados: $error'),
          ],
        ),
      ),
    );
  }
}

/// Card displaying a single month's calendar
class MonthCalendarCard extends ConsumerWidget {
  final int year;
  final int month;
  final Habit habit;
  final Color? categoryColor;
  final Map<String, HabitLog> logsMap;

  const MonthCalendarCard({
    super.key,
    required this.year,
    required this.month,
    required this.habit,
    this.categoryColor,
    required this.logsMap,
  });

  static const List<String> _monthNames = [
    'Janeiro', 'Fevereiro', 'Março', 'Abril',
    'Maio', 'Junho', 'Julho', 'Agosto',
    'Setembro', 'Outubro', 'Novembro', 'Dezembro',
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
            // Month header
            Text(
              _monthNames[month - 1],
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            
            // Weekday headers
            Row(
              children: _weekDays.map((day) {
                return Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 8),
            
            // Calendar grid
            _buildCalendarGrid(context, ref, daysInMonth, startWeekday, today),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    BuildContext context,
    WidgetRef ref,
    int daysInMonth,
    int startWeekday,
    String today,
  ) {
    final List<Widget> rows = [];
    int day = 1;

    // Calculate number of rows needed
    final totalCells = startWeekday + daysInMonth;
    final numRows = (totalCells / 7).ceil();

    for (int row = 0; row < numRows; row++) {
      final List<Widget> cells = [];
      
      for (int col = 0; col < 7; col++) {
        final cellIndex = row * 7 + col;
        
        if (cellIndex < startWeekday || day > daysInMonth) {
          // Empty cell
          cells.add(const Expanded(child: SizedBox(height: 36)));
        } else {
          final date = DateTime(year, month, day);
          final normalizedDate = HabitDateUtils.normalizeDate(date);
          final log = logsMap[normalizedDate];
          final isToday = normalizedDate == today;
          final isFuture = date.isAfter(DateTime.now());
          final isPast = !isFuture && !isToday;

          cells.add(
            Expanded(
              child: _DayCell(
                day: day,
                normalizedDate: normalizedDate,
                log: log,
                habit: habit,
                categoryColor: categoryColor,
                isToday: isToday,
                isFuture: isFuture,
                isPast: isPast,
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

/// Individual day cell widget
class _DayCell extends ConsumerWidget {
  final int day;
  final String normalizedDate;
  final HabitLog? log;
  final Habit habit;
  final Color? categoryColor;
  final bool isToday;
  final bool isFuture;
  final bool isPast;

  const _DayCell({
    required this.day,
    required this.normalizedDate,
    required this.log,
    required this.habit,
    this.categoryColor,
    required this.isToday,
    required this.isFuture,
    required this.isPast,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayMode = ref.watch(calendarDisplayModeProvider);
    final hasValue = log != null && log!.value != null && log!.value! > 0;
    final int totalChecks = habit.checkboxCount;
    final int doneChecks = log?.value?.toInt() ?? 0;
    final double completionFraction = habit.type == HabitType.boolean
        ? (doneChecks / totalChecks).clamp(0, 1)
        : (hasValue ? 1 : 0);
    
    // For boolean: check if all checkboxes are marked
    // For numeric: check if there's any value
    final isFullyCompleted = habit.type == HabitType.boolean
        ? (log?.value?.toInt() ?? 0) >= habit.checkboxCount
        : hasValue;
    
    // For boolean: partial completion (some but not all checkboxes)
    final isPartiallyCompleted = habit.type == HabitType.boolean &&
        hasValue &&
        (log!.value!.toInt() < habit.checkboxCount);

    return GestureDetector(
      onTap: isFuture ? null : () => _showEditDialog(context, ref),
      child: Container(
        height: 36,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: _getBaseColor(context, isFuture),
          borderRadius: BorderRadius.circular(8),
          border: isToday
              ? Border.all(
                  color: Theme.of(context).colorScheme.primary,
                  width: 2,
                )
              : null,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (completionFraction > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: completionFraction,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _getFillColor(context, isFullyCompleted),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            Center(
              child: _buildCellContent(
                context,
                displayMode,
                isFullyCompleted,
                isPartiallyCompleted,
                completionFraction,
                hasValue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCellContent(
    BuildContext context,
    CalendarDisplayMode displayMode,
    bool isFullyCompleted,
    bool isPartiallyCompleted,
    double completionFraction,
    bool hasValue,
  ) {
    String displayText;
    
    if (displayMode == CalendarDisplayMode.showValues) {
      if (hasValue) {
        // Show value for completed days
        if (habit.type == HabitType.boolean) {
          displayText = log!.value!.toInt().toString();
        } else {
          displayText = log!.value!.toStringAsFixed(
            log!.value! == log!.value!.truncateToDouble() ? 0 : 1,
          );
        }
      } else if (isPast) {
        // Past days without a value show 0 to improve readability
        displayText = '0';
      } else {
        // Keep day number for today/future with no value yet
        displayText = day.toString();
      }
    } else {
      displayText = day.toString();
    }

    return Text(
      displayText,
      style: TextStyle(
        color: _getTextColor(
          context,
          isFullyCompleted,
          isPartiallyCompleted,
          isFuture,
          completionFraction,
        ),
        fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
        fontSize: displayMode == CalendarDisplayMode.showValues && hasValue && log!.value! >= 100
            ? 8
            : 12,
      ),
    );
  }

  Color? _getBaseColor(BuildContext context, bool isFuture) {
    if (isFuture) {
      final color = Theme.of(context).colorScheme.surfaceContainerHighest;
      return color.withValues(alpha: 0.3);
    }
    return null;
  }

  Color _getFillColor(BuildContext context, bool isFullyCompleted) {
    final base = categoryColor ?? Theme.of(context).colorScheme.primary;
    if (isFullyCompleted) return base;
    return base.withValues(alpha: 0.7);
  }

  Color _getTextColor(
    BuildContext context,
    bool isFullyCompleted,
    bool isPartiallyCompleted,
    bool isFuture,
    double completionFraction,
  ) {
    if (completionFraction > 0 && categoryColor != null) {
      final brightness = ThemeData.estimateBrightnessForColor(categoryColor!);
      return brightness == Brightness.dark ? Colors.white : Colors.black;
    }
    if (isFullyCompleted) {
      return Theme.of(context).colorScheme.onPrimary;
    }
    if (isPartiallyCompleted) {
      return Theme.of(context).colorScheme.onPrimaryContainer;
    }
    if (isFuture) {
      final color = Theme.of(context).colorScheme.onSurfaceVariant;
      return color.withValues(alpha: 0.5);
    }
    return Theme.of(context).colorScheme.onSurface;
  }

  void _showEditDialog(BuildContext context, WidgetRef ref) {
    if (habit.type == HabitType.boolean) {
      _showBooleanDialog(context, ref);
    } else {
      _showNumericDialog(context, ref);
    }
  }

  void _showBooleanDialog(BuildContext context, WidgetRef ref) {
    final currentValue = log?.value?.toInt() ?? 0;
    
    showDialog(
      context: context,
      builder: (context) => _BooleanEditDialog(
        habitId: habit.id,
        habitName: habit.name,
        date: normalizedDate,
        checkboxCount: habit.checkboxCount,
        initialValue: currentValue,
      ),
    );
  }

  void _showNumericDialog(BuildContext context, WidgetRef ref) {
    final currentValue = log?.value;
    
    showDialog(
      context: context,
      builder: (context) => _NumericEditDialog(
        habitId: habit.id,
        habitName: habit.name,
        date: normalizedDate,
        initialValue: currentValue,
      ),
    );
  }
}

/// Dialog for editing boolean habit (checkboxes)
class _BooleanEditDialog extends ConsumerStatefulWidget {
  final String habitId;
  final String habitName;
  final String date;
  final int checkboxCount;
  final int initialValue;

  const _BooleanEditDialog({
    required this.habitId,
    required this.habitName,
    required this.date,
    required this.checkboxCount,
    required this.initialValue,
  });

  @override
  ConsumerState<_BooleanEditDialog> createState() => _BooleanEditDialogState();
}

class _BooleanEditDialogState extends ConsumerState<_BooleanEditDialog> {
  late List<bool> _checkboxValues;

  @override
  void initState() {
    super.initState();
    _checkboxValues = List.generate(
      widget.checkboxCount,
      (index) => index < widget.initialValue,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.habitName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatDate(widget.date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: List.generate(widget.checkboxCount, (index) {
              return FilterChip(
                label: Text('${index + 1}'),
                selected: _checkboxValues[index],
                onSelected: (selected) {
                  setState(() {
                    _checkboxValues[index] = selected;
                  });
                },
              );
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Salvar'),
        ),
      ],
    );
  }

  String _formatDate(String normalizedDate) {
    final parts = normalizedDate.split('-');
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  void _save() {
    final checkedCount = _checkboxValues.where((v) => v).length;
    final operations = ref.read(habitOperationsProvider);
    operations.updateBooleanHabitValue(widget.habitId, widget.date, checkedCount);
    Navigator.pop(context);
  }
}

/// Dialog for editing numeric habit
class _NumericEditDialog extends ConsumerStatefulWidget {
  final String habitId;
  final String habitName;
  final String date;
  final double? initialValue;

  const _NumericEditDialog({
    required this.habitId,
    required this.habitName,
    required this.date,
    required this.initialValue,
  });

  @override
  ConsumerState<_NumericEditDialog> createState() => _NumericEditDialogState();
}

class _NumericEditDialogState extends ConsumerState<_NumericEditDialog> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialValue != null && widget.initialValue! > 0
          ? widget.initialValue!.toStringAsFixed(
              widget.initialValue! == widget.initialValue!.truncateToDouble() ? 0 : 2,
            )
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.habitName),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _formatDate(widget.date),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Valor',
              border: OutlineInputBorder(),
              hintText: 'Ex: 5, 10.5, 30...',
            ),
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            // Clear value
            final operations = ref.read(habitOperationsProvider);
            operations.updateNumericHabitValue(widget.habitId, widget.date, null);
            Navigator.pop(context);
          },
          child: const Text('Limpar'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Salvar'),
        ),
      ],
    );
  }

  String _formatDate(String normalizedDate) {
    final parts = normalizedDate.split('-');
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  void _save() {
    final text = _controller.text.trim().replaceAll(',', '.');
    final value = double.tryParse(text);
    
    final operations = ref.read(habitOperationsProvider);
    operations.updateNumericHabitValue(widget.habitId, widget.date, value);
    Navigator.pop(context);
  }
}
