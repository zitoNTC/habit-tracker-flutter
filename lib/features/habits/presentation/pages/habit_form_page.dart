import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/features/habits/domain/models/habit.dart';
import 'package:habit_tracker/features/habits/presentation/providers/habit_providers.dart';

/// Page for creating or editing a habit
class HabitFormPage extends ConsumerStatefulWidget {
  final Habit? habit; // If provided, we're editing; otherwise, creating

  const HabitFormPage({super.key, this.habit});

  @override
  ConsumerState<HabitFormPage> createState() => _HabitFormPageState();
}

class _HabitFormPageState extends ConsumerState<HabitFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  HabitType _selectedType = HabitType.boolean;
  int _checkboxCount = 1;
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    if (widget.habit != null) {
      _nameController.text = widget.habit!.name;
      _selectedType = widget.habit!.type;
      _checkboxCount = widget.habit!.checkboxCount;
      _selectedCategoryId = widget.habit!.categoryId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveHabit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final operations = ref.read(habitOperationsProvider);
    final now = DateTime.now();

    Habit? resultHabit;
    
    if (widget.habit != null) {
      // Update existing habit
      final updatedHabit = widget.habit!.copyWith(
        name: _nameController.text.trim(),
        type: _selectedType,
        checkboxCount: _selectedType == HabitType.boolean ? _checkboxCount : 1,
        categoryId: _selectedCategoryId,
        updatedAt: now,
      );
      await operations.updateHabit(updatedHabit);
      resultHabit = updatedHabit;
    } else {
      // Create new habit
      final newHabit = Habit(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        type: _selectedType,
        checkboxCount: _selectedType == HabitType.boolean ? _checkboxCount : 1,
        categoryId: _selectedCategoryId,
        createdAt: now,
        updatedAt: now,
      );
      await operations.createHabit(newHabit);
      resultHabit = newHabit;
    }

    if (mounted) {
      Navigator.pop(context, resultHabit);
    }
  }

  Future<void> _deleteHabit() async {
    if (widget.habit == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deletar hábito?'),
        content: Text(
          'Tem certeza que deseja deletar "${widget.habit!.name}"? '
          'Todos os registros deste hábito serão perdidos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Deletar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final operations = ref.read(habitOperationsProvider);
      await operations.deleteHabit(widget.habit!.id);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.habit != null;
    final categoriesAsync = ref.watch(categoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar Hábito' : 'Novo Hábito'),
        actions: [
          if (isEditing)
            IconButton(
              onPressed: _deleteHabit,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Remover hábito',
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Name field
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nome do hábito',
                hintText: 'Ex: Correr, Academia, Leitura...',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.words,
              maxLength: 50,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Por favor, insira um nome';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),

            // Type selection
            Text(
              'Tipo de acompanhamento',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            SegmentedButton<HabitType>(
              segments: const [
                ButtonSegment<HabitType>(
                  value: HabitType.boolean,
                  label: Text('Booleano'),
                  icon: Icon(Icons.check_box),
                ),
                ButtonSegment<HabitType>(
                  value: HabitType.numeric,
                  label: Text('Numérico'),
                  icon: Icon(Icons.numbers),
                ),
              ],
              selected: {_selectedType},
              onSelectionChanged: (Set<HabitType> newSelection) {
                setState(() {
                  _selectedType = newSelection.first;
                });
              },
            ),
            const SizedBox(height: 8),
            Text(
              _selectedType == HabitType.boolean
                  ? 'Marcar checkboxes para indicar conclusão'
                  : 'Inserir um valor numérico (ex: 5 km, 30 min)',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
            
            // Checkbox count selector (only for boolean type)
            if (_selectedType == HabitType.boolean) ...[
              const SizedBox(height: 24),
              Text(
                'Quantidade de checkboxes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton.filled(
                    onPressed: _checkboxCount > 1
                        ? () => setState(() => _checkboxCount--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '$_checkboxCount',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(width: 16),
                  IconButton.filled(
                    onPressed: _checkboxCount < 10
                        ? () => setState(() => _checkboxCount++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Quantos checkboxes você quer marcar por dia',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],

            const SizedBox(height: 24),
            Text(
              'Categoria',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            categoriesAsync.when(
              data: (categories) {
                final hasSelected = categories.any((c) => c.id == _selectedCategoryId);
                if (!hasSelected && _selectedCategoryId != null) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() => _selectedCategoryId = null);
                    }
                  });
                }
                final selectedValue = hasSelected ? _selectedCategoryId : null;

                final items = [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Sem categoria'),
                  ),
                  ...categories.map(
                    (c) => DropdownMenuItem<String?>(
                      value: c.id,
                      child: Row(
                        children: [
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: Color(c.colorValue),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(c.name),
                        ],
                      ),
                    ),
                  ),
                ];

                return DropdownButtonFormField<String?>(
                  value: selectedValue,
                  items: items,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) => setState(() => _selectedCategoryId = value),
                );
              },
              loading: () => const LinearProgressIndicator(minHeight: 2),
              error: (_, __) => const Text('Erro ao carregar categorias'),
            ),

            const SizedBox(height: 32),

            // Save button
            FilledButton(
              onPressed: _saveHabit,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(isEditing ? 'Salvar alterações' : 'Criar hábito'),
            ),
            if (isEditing) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _deleteHabit,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Remover hábito'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                  side: BorderSide(color: Theme.of(context).colorScheme.error),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
