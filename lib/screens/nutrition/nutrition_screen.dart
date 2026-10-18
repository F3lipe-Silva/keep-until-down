import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../repositories/nutrition_repository.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import 'recipe_editor_screen.dart';
import 'nutrition_goals_view.dart';

class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  final _repository = NutritionRepository();
  DateTime _selectedDay = DateTime.now();
  bool _showWeeklyOverview = true;
  int _tab = 0;
  int _section = 0;
  String _query = '';

  @override
  void initState() {
    super.initState();
    AppDataService.dataRevision.addListener(_onDataReloaded);
  }

  @override
  void dispose() {
    AppDataService.dataRevision.removeListener(_onDataReloaded);
    super.dispose();
  }

  void _onDataReloaded() {
    if (mounted) setState(() {});
  }

  DateTime get _weekStart {
    final day = DateTime(
      _selectedDay.year,
      _selectedDay.month,
      _selectedDay.day,
    );
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';

  String _quantity(double quantity) {
    final rounded = quantity.toStringAsFixed(1);
    return rounded.endsWith('.0')
        ? rounded.substring(0, rounded.length - 2)
        : rounded;
  }

  void _changeWeek(int weeks) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: weeks * 7));
    });
  }

  Future<void> _openEditor([MealRecipe? recipe]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => RecipeEditorScreen(recipe: recipe)),
    );
    if (mounted && changed == true) setState(() {});
  }

  void _showError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Não foi possível concluir: $error')),
    );
  }

  Future<void> _chooseMeal(MealSlot slot, {DateTime? day}) async {
    final mealDay = day ?? _selectedDay;
    if (_repository.recipes.isEmpty) {
      setState(() => _tab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadastre uma receita antes de montar o cardápio.'),
        ),
      );
      return;
    }
    final existing = _repository.mealFor(mealDay, slot);
    String? selectedId = existing?.recipeId;
    int portions = existing?.portions ?? 1;
    String note = existing?.note ?? '';
    String recipeFilter = '';
    final decision =
        await showModalBottomSheet<
          ({String? recipeId, int portions, String note})
        >(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppColors.surfaceContainerHigh,
          showDragHandle: true,
          builder: (sheetContext) => StatefulBuilder(
            builder: (context, update) => Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      (MediaQuery.sizeOf(context).height -
                          MediaQuery.viewInsetsOf(context).bottom) *
                      0.90,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryContainer
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: const Icon(
                                      Icons.restaurant_menu_rounded,
                                      color: AppColors.primaryContainer,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${slot.label} · ${_dateLabel(mealDay)}',
                                          style: const TextStyle(
                                            fontSize: 21,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'Escolha sua receita',
                                          style: const TextStyle(
                                            color: AppColors.onSurfaceVariant,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: 'Fechar seletor',
                                    onPressed: () =>
                                        Navigator.pop(sheetContext),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                decoration: const InputDecoration(
                                  labelText: 'Buscar receita',
                                  prefixIcon: Icon(Icons.search),
                                ),
                                onChanged: (value) => update(
                                  () =>
                                      recipeFilter = value.trim().toLowerCase(),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Material(
                                color: AppColors.surfaceContainer,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: const BorderSide(
                                    color: AppColors.outlineVariant,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: SizedBox(
                                  height:
                                      (MediaQuery.sizeOf(context).height * 0.20)
                                          .clamp(104.0, 196.0),
                                  child: Builder(
                                    builder: (context) {
                                      final matches = _repository.recipes
                                          .where(
                                            (recipe) => recipe.name
                                                .toLowerCase()
                                                .contains(recipeFilter),
                                          )
                                          .toList();
                                      if (matches.isEmpty) {
                                        return const Center(
                                          child: Text(
                                            'Nenhuma receita encontrada',
                                          ),
                                        );
                                      }
                                      return ListView.builder(
                                        itemCount: matches.length,
                                        itemBuilder: (context, index) {
                                          final recipe = matches[index];
                                          final active =
                                              selectedId == recipe.id;
                                          return ListTile(
                                            dense: true,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 14,
                                                  vertical: 3,
                                                ),
                                            title: Text(
                                              recipe.name,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: active
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: active
                                                    ? AppColors.primary
                                                    : AppColors.onSurface,
                                              ),
                                            ),
                                            selectedTileColor: AppColors
                                                .primaryContainer
                                                .withValues(alpha: 0.12),
                                            leading: Icon(
                                              active
                                                  ? Icons.check_circle_rounded
                                                  : Icons.circle_outlined,
                                              color: active
                                                  ? AppColors.primaryContainer
                                                  : AppColors.onSurfaceVariant,
                                            ),
                                            selected: active,
                                            onTap: () => update(
                                              () => selectedId = recipe.id,
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ),
                              if (selectedId != null) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                      color: AppColors.primaryContainer,
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        'Selecionada: ${_repository.recipeById(selectedId!)?.name ?? ''}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.primaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainer,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    const Expanded(child: Text('Porções')),
                                    IconButton.filledTonal(
                                      tooltip: 'Menos uma porção',
                                      onPressed: portions == 1
                                          ? null
                                          : () => update(() => portions--),
                                      icon: const Icon(Icons.remove, size: 19),
                                    ),
                                    SizedBox(
                                      width: 42,
                                      child: Text(
                                        '$portions',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      tooltip: 'Mais uma porção',
                                      onPressed: portions == 20
                                          ? null
                                          : () => update(() => portions++),
                                      icon: const Icon(Icons.add, size: 19),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                initialValue: note,
                                maxLength: 300,
                                maxLines: 3,
                                minLines: 1,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: const InputDecoration(
                                  labelText:
                                      'Observação desta refeição (opcional)',
                                  hintText:
                                      'Ex.: levar marmita, trocar acompanhamento...',
                                ),
                                onChanged: (value) => note = value,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.outlineVariant),
                          ),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                        child: Row(
                          children: [
                            if (existing != null)
                              TextButton.icon(
                                onPressed: () => Navigator.pop(sheetContext, (
                                  recipeId: null,
                                  portions: 1,
                                  note: '',
                                )),
                                icon: const Icon(Icons.delete_outline),
                                label: const Text('Retirar'),
                              ),
                            const Spacer(),
                            FilledButton.icon(
                              onPressed: selectedId == null
                                  ? null
                                  : () => Navigator.pop(sheetContext, (
                                      recipeId: selectedId,
                                      portions: portions,
                                      note: note,
                                    )),
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primaryContainer,
                                foregroundColor: AppColors.onPrimaryFixed,
                                minimumSize: const Size(132, 48),
                              ),
                              icon: const Icon(Icons.check),
                              label: Text(
                                existing == null ? 'Adicionar' : 'Substituir',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    if (decision == null || !mounted) return;
    try {
      if (decision.recipeId == null) {
        await _repository.removeMeal(mealDay, slot);
      } else {
        await _repository.setMeal(
          mealDay,
          slot,
          decision.recipeId!,
          portions: decision.portions,
          note: decision.note,
        );
      }
      if (mounted) setState(() {});
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _confirmDelete(MealRecipe recipe) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir receita?'),
        content: Text(
          '"${recipe.name}" será excluída, inclusive das refeições agendadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Excluir',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await _repository.deleteRecipe(recipe.id);
      if (mounted) setState(() {});
    } catch (error) {
      _showError(error);
    }
  }

  Future<void> _copyPreviousWeek() async {
    try {
      final added = await _repository.copyWeek(
        _weekStart.subtract(const Duration(days: 7)),
        _weekStart,
      );
      if (!mounted) return;
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added == 0
                ? 'Nada para copiar. As refeições existentes foram preservadas.'
                : '$added refeições adicionadas aos espaços vazios desta semana.',
          ),
        ),
      );
    } catch (error) {
      _showError(error);
    }
  }

  void _viewRecipe(MealRecipe recipe) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(
                recipe.name,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${recipe.preparationMinutes} min · rende ${recipe.servings} porções',
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              if (recipe.calories != null)
                Text(
                  'Por porção (estimativa): ${_quantity(recipe.calories!)} kcal'
                  '${recipe.proteinGrams == null ? '' : ' · P ${_quantity(recipe.proteinGrams!)} g'}'
                  '${recipe.carbsGrams == null ? '' : ' · C ${_quantity(recipe.carbsGrams!)} g'}'
                  '${recipe.fatGrams == null ? '' : ' · G ${_quantity(recipe.fatGrams!)} g'}',
                ),
              if (recipe.calories != null) const SizedBox(height: 16),
              const Text(
                'INGREDIENTES',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(height: 10),
              for (final ingredient in recipe.ingredients)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    '• ${_quantity(ingredient.quantity)} ${ingredient.unit} de ${ingredient.name}',
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                'MODO DE PREPARO',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryContainer,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                recipe.instructions.isEmpty
                    ? 'Sem instruções cadastradas.'
                    : recipe.instructions,
                style: const TextStyle(height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _weekPicker({bool showDayStrip = true}) {
    final start = _weekStart;
    const names = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Semana anterior',
              onPressed: () => _changeWeek(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_dateLabel(start)} — ${_dateLabel(start.add(const Duration(days: 6)))}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próxima semana',
              onPressed: () => _changeWeek(1),
              icon: const Icon(Icons.chevron_right),
            ),
            IconButton(
              tooltip: 'Hoje',
              onPressed: () => setState(() => _selectedDay = DateTime.now()),
              icon: const Icon(Icons.today),
            ),
          ],
        ),
        if (showDayStrip)
          Row(
            children: List.generate(7, (index) {
              final date = start.add(Duration(days: index));
              final active = mealDateKey(date) == mealDateKey(_selectedDay);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => setState(() {
                      _selectedDay = date;
                      _showWeeklyOverview = false;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        color: active
                            ? AppColors.primaryContainer
                            : AppColors.surfaceContainer,
                      ),
                      child: Column(
                        children: [
                          Text(
                            names[index],
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: active
                                  ? AppColors.onPrimaryFixed
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: active
                                  ? AppColors.onPrimaryFixed
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
      ],
    );
  }

  Widget _mealCard(MealSlot slot) {
    final meal = _repository.mealFor(_selectedDay, slot);
    final recipe = meal == null ? null : _repository.recipeById(meal.recipeId);
    final icon = switch (slot) {
      MealSlot.breakfast => Icons.free_breakfast_outlined,
      MealSlot.lunch => Icons.lunch_dining_outlined,
      MealSlot.snack => Icons.local_cafe_outlined,
      MealSlot.dinner => Icons.dinner_dining_outlined,
    };
    return Card(
      color: AppColors.surfaceContainer,
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => _chooseMeal(slot),
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Icon(icon, size: 27, color: AppColors.primaryContainer),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            slot.label,
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            recipe?.name ?? 'Escolher receita',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          if (meal != null && recipe != null)
                            Text(
                              '${meal.portions} ${meal.portions == 1 ? 'porção' : 'porções'} · ${recipe.preparationMinutes} min',
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      recipe == null
                          ? Icons.add_circle_outline
                          : Icons.swap_horiz,
                      color: AppColors.primaryContainer,
                    ),
                  ],
                ),
              ),
            ),
            if (meal != null && recipe != null) ...[
              if (recipe.calories != null || recipe.proteinGrams != null) ...[
                const SizedBox(height: 8),
                Text(
                  [
                    if (recipe.calories != null)
                      '${_quantity(recipe.calories! * meal.portions)} kcal',
                    if (recipe.proteinGrams != null)
                      'P ${_quantity(recipe.proteinGrams! * meal.portions)} g',
                    if (recipe.carbsGrams != null)
                      'C ${_quantity(recipe.carbsGrams! * meal.portions)} g',
                    if (recipe.fatGrams != null)
                      'G ${_quantity(recipe.fatGrams! * meal.portions)} g',
                  ].join(' · '),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
              const Divider(height: 24, color: AppColors.outlineVariant),
              Text(
                'Ingredientes para ${meal.portions} ${meal.portions == 1 ? 'porção' : 'porções'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 7),
              if (recipe.ingredients.isEmpty)
                const Text(
                  'Ingredientes ainda não cadastrados.',
                  style: TextStyle(color: AppColors.onSurfaceVariant),
                ),
              for (final ingredient in recipe.ingredients)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    '• ${_quantity(ingredient.quantity * meal.portions / (recipe.servings > 0 ? recipe.servings : 1))} ${ingredient.unit} de ${ingredient.name}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              if (recipe.instructions.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  recipe.instructions,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
              if (meal.note.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Observação',
                        style: TextStyle(
                          color: AppColors.primaryContainer,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(meal.note),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => _viewRecipe(recipe),
                    icon: const Icon(Icons.menu_book_outlined, size: 17),
                    label: const Text('Ver receita completa'),
                  ),
                  TextButton.icon(
                    onPressed: () => _chooseMeal(slot),
                    icon: const Icon(Icons.edit_note_outlined, size: 19),
                    label: Text(
                      meal.note.isEmpty
                          ? 'Adicionar observação'
                          : 'Editar observação',
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCalendar() {
    final count = MealSlot.values
        .where((slot) => _repository.mealFor(_selectedDay, slot) != null)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _weekPicker(showDayStrip: !_showWeeklyOverview),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(
              value: true,
              label: Text('Semana'),
              icon: Icon(Icons.view_agenda_outlined),
            ),
            ButtonSegment(
              value: false,
              label: Text('Dia'),
              icon: Icon(Icons.today_outlined),
            ),
          ],
          selected: {_showWeeklyOverview},
          onSelectionChanged: (value) =>
              setState(() => _showWeeklyOverview = value.first),
        ),
        const SizedBox(height: 12),
        if (_showWeeklyOverview)
          _weeklyOverview()
        else ...[
          Text(
            '${_dateLabel(_selectedDay)} · $count de 4 refeições planejadas',
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
          for (final slot in MealSlot.values) _mealCard(slot),
        ],
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _copyPreviousWeek,
              icon: const Icon(Icons.content_copy_outlined),
              label: const Text('Repetir semana anterior'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _tab = 2),
              icon: const Icon(Icons.shopping_basket_outlined),
              label: const Text('Ver compras da semana'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _weeklyOverview() {
    final start = _weekStart;
    const dayNames = [
      'Segunda',
      'Terça',
      'Quarta',
      'Quinta',
      'Sexta',
      'Sábado',
      'Domingo',
    ];
    final filled = _repository.plannedMeals.where((meal) {
      final date = DateTime.tryParse(meal.day);
      return date != null &&
          !date.isBefore(start) &&
          date.isBefore(start.add(const Duration(days: 7)));
    }).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$filled de 28 refeições planejadas · toque em qualquer refeição para editar',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 8),
        for (var index = 0; index < 7; index++)
          _weekDayCard(start.add(Duration(days: index)), dayNames[index]),
      ],
    );
  }

  Widget _weekDayCard(DateTime day, String dayName) {
    final planned = MealSlot.values
        .where((slot) => _repository.mealFor(day, slot) != null)
        .length;
    final isToday = mealDateKey(day) == mealDateKey(DateTime.now());
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      color: AppColors.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '$dayName · ${_dateLabel(day)}${isToday ? ' · Hoje' : ''}',
                    style: const TextStyle(
                      color: AppColors.primaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '$planned/4',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: 'Ver detalhes do dia ${_dateLabel(day)}',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() {
                    _selectedDay = day;
                    _showWeeklyOverview = false;
                  }),
                  icon: const Icon(Icons.open_in_new, size: 18),
                ),
              ],
            ),
            for (final slot in MealSlot.values)
              Builder(
                builder: (context) {
                  final meal = _repository.mealFor(day, slot);
                  final recipe = meal == null
                      ? null
                      : _repository.recipeById(meal.recipeId);
                  return InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _chooseMeal(slot, day: day),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 93,
                            child: Text(
                              slot.label,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  recipe?.name ?? '+ Escolher receita',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: recipe == null
                                        ? FontWeight.normal
                                        : FontWeight.w600,
                                    color: recipe == null
                                        ? AppColors.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                                if (meal != null && meal.note.isNotEmpty)
                                  Text(
                                    meal.note,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (meal != null && meal.portions > 1)
                            Text(
                              '${meal.portions}×',
                              style: const TextStyle(fontSize: 12),
                            ),
                          const SizedBox(width: 5),
                          Icon(
                            recipe == null ? Icons.add : Icons.edit_outlined,
                            size: 16,
                            color: AppColors.primaryContainer,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecipes() {
    final recipes = _repository.recipes
        .where(
          (recipe) => recipe.name.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${_repository.recipes.length} receitas disponíveis',
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openEditor(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              icon: const Icon(Icons.add),
              label: const Text('Nova receita'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar receitas',
          ),
        ),
        if (recipes.isEmpty)
          _emptyMessage(
            _repository.recipes.isEmpty
                ? 'Crie sua primeira receita com ingredientes e modo de preparo.'
                : 'Nenhuma receita encontrada.',
          ),
        for (final recipe in recipes)
          Card(
            color: AppColors.surfaceContainer,
            margin: const EdgeInsets.only(top: 12),
            child: ListTile(
              contentPadding: const EdgeInsets.only(
                left: 16,
                right: 6,
                top: 8,
                bottom: 8,
              ),
              leading: const CircleAvatar(
                backgroundColor: AppColors.surfaceContainerHighest,
                child: Icon(
                  Icons.restaurant_menu,
                  color: AppColors.primaryContainer,
                ),
              ),
              title: Text(
                recipe.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${recipe.preparationMinutes} min · ${recipe.servings} porções · ${recipe.ingredients.length} ingredientes',
              ),
              onTap: () => _viewRecipe(recipe),
              trailing: PopupMenuButton<String>(
                tooltip: 'Ações da receita',
                onSelected: (action) {
                  if (action == 'edit') _openEditor(recipe);
                  if (action == 'delete') _confirmDelete(recipe);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar')),
                  PopupMenuItem(value: 'delete', child: Text('Excluir')),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _shoppingAmount(ShoppingIngredient item) {
    final value = item.quantity;
    if (item.unit == 'g' && value >= 1000) {
      return '${_quantityForShopping(value / 1000, 2)} kg';
    }
    if (item.unit == 'ml' && value >= 1000) {
      return '${_quantityForShopping(value / 1000, 2)} L';
    }
    if (item.unit == 'un') return '${value.ceil()} un';
    return '${_quantityForShopping(value, 1)} ${item.unit}';
  }

  String _quantityForShopping(double value, int decimals) => value
      .toStringAsFixed(decimals)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '')
      .replaceAll('.', ',');

  String _shoppingCategory(ShoppingIngredient item) {
    final name = item.name.toLowerCase();
    if (name.contains('frango') ||
        name.contains('carne') ||
        name.contains('ovo') ||
        name.contains('peixe')) {
      return 'Frango e proteínas';
    }
    if (name.contains('arroz') ||
        name.contains('feijão') ||
        name.contains('macarrão') ||
        name.contains('aveia') ||
        name.contains('farinha') ||
        name.contains('pão')) {
      return 'Grãos e massas';
    }
    if ([
      'abóbora',
      'abobrinha',
      'alho',
      'banana',
      'batata',
      'cenoura',
      'cebola',
      'legume',
      'limão',
      'mandioca',
      'repolho',
      'salada',
      'tomate',
      'verdura',
      'fruta',
    ].any(name.contains)) {
      return 'Hortifruti';
    }
    return 'Outros itens';
  }

  Widget _buildShoppingList() {
    final list = _repository.shoppingList(_weekStart);
    final end = _weekStart.add(const Duration(days: 7));
    final plannedDays = _repository.plannedMeals
        .where((meal) {
          final day = DateTime.tryParse(meal.day);
          return day != null && !day.isBefore(_weekStart) && day.isBefore(end);
        })
        .map((meal) => meal.day)
        .toSet()
        .length;
    final checked = _repository.checkedShoppingKeys(_weekStart);
    final checkedCount = list
        .where((item) => checked.contains(_repository.shoppingItemKey(item)))
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => _changeWeek(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                'Compras · ${_dateLabel(_weekStart)} a ${_dateLabel(_weekStart.add(const Duration(days: 6)))}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _changeWeek(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          '$plannedDays de 7 dias com refeições escolhidas',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 5),
        Text(
          plannedDays < 7
              ? 'A lista soma somente as receitas escolhidas na semana. Complete os outros dias do Cardápio para ver a compra semanal inteira.'
              : 'Total da semana calculado pelas receitas e porções do Cardápio.',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        if (list.isEmpty)
          _emptyMessage(
            'Planeje refeições no cardápio para montar sua lista de compras.',
          ),
        if (list.isNotEmpty) ...[
          Text(
            '$checkedCount de ${list.length} itens marcados',
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          for (final category in [
            'Frango e proteínas',
            'Grãos e massas',
            'Hortifruti',
            'Outros itens',
          ]) ...[
            if (list.any((item) => _shoppingCategory(item) == category)) ...[
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 6),
                child: Text(
                  category,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryContainer,
                  ),
                ),
              ),
              for (final item in list.where(
                (item) => _shoppingCategory(item) == category,
              ))
                Card(
                  color: AppColors.surfaceContainer,
                  child: CheckboxListTile(
                    activeColor: AppColors.primaryContainer,
                    checkColor: AppColors.onPrimaryFixed,
                    value: checked.contains(_repository.shoppingItemKey(item)),
                    onChanged: (value) async {
                      try {
                        await _repository.setShoppingItemChecked(
                          _weekStart,
                          item,
                          value == true,
                        );
                        if (mounted) setState(() {});
                      } catch (error) {
                        _showError(error);
                      }
                    },
                    title: Text(item.name),
                    subtitle: Text(_shoppingAmount(item)),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 12),
          const Text(
            'Pesos somados conforme as porções. Arroz, feijão e macarrão cozidos são convertidos para peso cru aproximado na compra (arroz e macarrão ÷ 3; feijão ÷ 2,5). Frango com osso inclui o peso do osso. Confira o que já tem em casa antes de comprar.',
            style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _emptyMessage(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 18),
    child: Center(
      child: Column(
        children: [
          const Icon(
            Icons.ramen_dining_outlined,
            size: 42,
            color: AppColors.primaryContainer,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
          children: [
            const Text(
              'NUTRIÇÃO',
              style: TextStyle(
                color: AppColors.primaryContainer,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Nutrição',
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Metas, medidas e refeições disponíveis mesmo sem internet.',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => setState(() => _section = 0),
                    icon: const Icon(Icons.monitor_heart_outlined, size: 18),
                    label: const Text(
                      'Metas e biometria',
                      textAlign: TextAlign.center,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _section == 0
                          ? AppColors.primaryContainer
                          : AppColors.surfaceContainer,
                      foregroundColor: _section == 0
                          ? AppColors.onPrimaryFixed
                          : AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => setState(() => _section = 1),
                    icon: const Icon(Icons.restaurant_menu, size: 18),
                    label: const Text('Cardápio'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _section == 1
                          ? AppColors.primaryContainer
                          : AppColors.surfaceContainer,
                      foregroundColor: _section == 1
                          ? AppColors.onPrimaryFixed
                          : AppColors.primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_section == 0)
              NutritionGoalsView(
                key: ValueKey(AppDataService.dataRevision.value),
              ),
            if (_section == 1) ...[
              Row(
                children: [
                  for (final (index, icon, label) in [
                    (0, Icons.calendar_today_outlined, 'Cardápio'),
                    (1, Icons.menu_book_outlined, 'Receitas'),
                    (2, Icons.shopping_cart_outlined, 'Compras'),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 5),
                        child: ChoiceChip(
                          label: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(icon, size: 15),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          selected: _tab == index,
                          showCheckmark: false,
                          selectedColor: AppColors.primaryContainer,
                          labelStyle: TextStyle(
                            color: _tab == index
                                ? AppColors.onPrimaryFixed
                                : AppColors.primary,
                            fontSize: 12,
                          ),
                          onSelected: (_) => setState(() => _tab = index),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              if (_tab == 0)
                _buildCalendar()
              else if (_tab == 1)
                _buildRecipes()
              else
                _buildShoppingList(),
            ],
          ],
        ),
      ),
    );
  }
}
