import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_category.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';
import 'package:habit_tracker/features/habits/presentation/pages/habit_form_page.dart';
import 'package:habit_tracker/features/habits/presentation/widgets/year_calendar.dart';
import 'package:habit_tracker/features/habits/presentation/widgets/general_year_calendar.dart';

/// Main home page with habit selector and year calendar
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsProvider);
    final selectedHabitId = ref.watch(selectedHabitIdProvider);
    final selectedHabit = ref.watch(selectedHabitProvider);
    final selectedYear = ref.watch(selectedYearProvider);
    final isGeneralSelected = selectedHabitId == generalCalendarId;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
            tooltip: 'Menu',
          ),
        ),
        title: null,
        actions: [
          // Edit habit button (only when a habit is selected)
          if (selectedHabit != null)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _editHabit(context, ref, selectedHabit),
              tooltip: 'Editar hábito',
            ),
          // Year selector
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () {
              ref.read(selectedYearProvider.notifier).state = selectedYear - 1;
            },
            tooltip: 'Ano anterior',
          ),
          Center(
            child: Text(
              selectedYear.toString(),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: selectedYear >= DateTime.now().year
                ? null
                : () {
                    ref.read(selectedYearProvider.notifier).state = selectedYear + 1;
                  },
            tooltip: 'Próximo ano',
          ),
          const SizedBox(width: 8),
          // Habit dropdown
          habitsAsync.when(
            data: (habits) => _HabitDropdown(
              habits: habits,
              selectedHabitId: selectedHabitId,
              onChanged: (id) {
                ref.read(selectedHabitIdProvider.notifier).state = id;
              },
            ),
            loading: () => const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            error: (_, __) => const Icon(Icons.error_outline),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: const _AppDrawer(),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return _buildEmptyState(context);
          }

          if (isGeneralSelected) {
            return const GeneralYearCalendar();
          }

          if (selectedHabitId == null) {
            return _buildSelectHabitPrompt(context);
          }

          return const YearCalendar();
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              const Text('Erro ao carregar hábitos'),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: const TextStyle(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const HabitFormPage(),
            ),
          );
          // If a new habit was created, select it
          if (result is Habit) {
            ref.read(selectedHabitIdProvider.notifier).state = result.id;
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Novo Hábito'),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'Nenhum hábito criado ainda',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Toque no botão + para criar seu primeiro hábito',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSelectHabitPrompt(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.touch_app,
            size: 64,
            color: Theme.of(context).colorScheme.outline,
          ),
          const SizedBox(height: 16),
          Text(
            'Selecione um hábito',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Use o menu no canto superior direito\npara escolher qual hábito visualizar',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _editHabit(BuildContext context, WidgetRef ref, Habit habit) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HabitFormPage(habit: habit),
      ),
    );
  }
}

/// Dropdown button for selecting a habit
class _HabitDropdown extends StatelessWidget {
  final List<Habit> habits;
  final String? selectedHabitId;
  final ValueChanged<String?> onChanged;

  const _HabitDropdown({
    required this.habits,
    required this.selectedHabitId,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.filter_list),
      tooltip: 'Selecionar hábito',
      onSelected: onChanged,
      itemBuilder: (context) {
        final List<PopupMenuEntry<String>> items = [];

        final isGeneralSelected = selectedHabitId == generalCalendarId;
        items.add(
          PopupMenuItem<String>(
            value: generalCalendarId,
            child: Row(
              children: [
                if (isGeneralSelected)
                  Icon(
                    Icons.check,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  )
                else
                  const SizedBox(width: 18),
                const SizedBox(width: 8),
                const Text('Geral'),
              ],
            ),
          ),
        );

        items.add(const PopupMenuDivider());

        items.addAll(habits.map((habit) {
          final isSelected = habit.id == selectedHabitId;
          return PopupMenuItem<String>(
            value: habit.id,
            child: Row(
              children: [
                if (isSelected)
                  Icon(
                    Icons.check,
                    size: 18,
                    color: Theme.of(context).colorScheme.primary,
                  )
                else
                  const SizedBox(width: 18),
                const SizedBox(width: 8),
                Text(habit.name),
              ],
            ),
          );
        }));

        return items;
      },
    );
  }
}

/// App drawer with settings
class _AppDrawer extends ConsumerWidget {
  const _AppDrawer();

  static const _categoryColors = <Color>[
    Colors.blue,
    Colors.green,
    Colors.orange,
    Colors.purple,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
    Colors.brown,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final displayMode = ref.watch(calendarDisplayModeProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final backupService = ref.read(backupServiceProvider);

    return Drawer(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Configurações',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const Divider(),
            // Display mode switch without helper texts
            ListTile(
              leading: Icon(
                displayMode == CalendarDisplayMode.dates
                    ? Icons.calendar_today
                    : Icons.tag,
              ),
              title: SegmentedButton<CalendarDisplayMode>(
                segments: const [
                  ButtonSegment<CalendarDisplayMode>(
                    value: CalendarDisplayMode.dates,
                    icon: Icon(Icons.calendar_today),
                    label: Text('Datas'),
                  ),
                  ButtonSegment<CalendarDisplayMode>(
                    value: CalendarDisplayMode.showValues,
                    icon: Icon(Icons.tag),
                    label: Text('Valores'),
                  ),
                ],
                selected: {displayMode},
                onSelectionChanged: (Set<CalendarDisplayMode> newSelection) {
                  ref.read(calendarDisplayModeProvider.notifier).state =
                      newSelection.first;
                },
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.folder_shared_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Meus dados',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.file_download_outlined),
              title: const Text('Exportar'),
              subtitle: const Text('Salva hábitos, categorias e registros em JSON'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final path = await backupService.exportBackup();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        path == null
                            ? 'Exportação cancelada'
                            : 'Backup salvo em: $path',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Erro ao exportar: $e')),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.file_upload_outlined),
              title: const Text('Importar'),
              subtitle: const Text('Substitui dados atuais por um backup'),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  final path = await backupService.importBackup();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        path == null
                            ? 'Importação cancelada'
                            : 'Backup importado de: $path',
                      ),
                    ),
                  );
                } catch (e) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Erro ao importar: $e')),
                  );
                }
              },
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.category,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Categorias',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
            categoriesAsync.when(
              data: (categories) {
                if (categories.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      'Nenhuma categoria criada',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                    ),
                  );
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((category) {
                      final color = Color(category.colorValue);
                      final brightness = ThemeData.estimateBrightnessForColor(color);
                      return Chip(
                        label: Text(category.name),
                        backgroundColor: color,
                        labelStyle: TextStyle(
                          color: brightness == Brightness.dark ? Colors.white : Colors.black,
                        ),
                      );
                    }).toList(),
                  ),
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: LinearProgressIndicator(minHeight: 2),
              ),
              error: (_, __) => const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('Erro ao carregar categorias'),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _showCreateCategoryDialog(context, ref),
                      icon: const Icon(Icons.add),
                      label: const Text('Criar categoria'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showDeleteCategoryDialog(context, ref),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Deletar categoria'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateCategoryDialog(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    Color selectedColor = _categoryColors.first;

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Nova categoria'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nome',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Cor',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categoryColors.map((color) {
                      final isSelected = selectedColor.value == color.value;
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = color),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: Theme.of(context).colorScheme.onSurface,
                                    width: 2,
                                  )
                                : null,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) return;

                    final now = DateTime.now();
                    final category = HabitCategory(
                      id: now.microsecondsSinceEpoch.toString(),
                      name: name,
                      colorValue: selectedColor.value,
                      createdAt: now,
                      updatedAt: now,
                    );

                    await ref.read(categoryOperationsProvider).createCategory(category);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Salvar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _showDeleteCategoryDialog(BuildContext context, WidgetRef ref) async {
    final categories = ref.read(categoriesProvider).value ?? [];
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não há categorias para deletar.')),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Deletar categoria'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(category.colorValue),
                  ),
                  title: Text(category.name),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await ref
                          .read(categoryOperationsProvider)
                          .deleteCategory(category.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fechar'),
            ),
          ],
        );
      },
    );
  }
}
