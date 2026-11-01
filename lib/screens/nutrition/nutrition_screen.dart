import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../models/nutrition_goals.dart';
import '../../repositories/nutrition_repository.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/profile_avatar_button.dart';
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
  String _ingredientQuery = '';
  String _selectedIngredientCategory = 'Todos';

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
    int pickerTab = 0;
    final decision = await showModalBottomSheet<({String? recipeId, int portions, String note})>(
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
                  0.92,
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 14, 0),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer.withValues(
                            alpha: 0.12,
                          ),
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${slot.label} · ${_dateLabel(mealDay)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              pickerTab == 0
                                  ? 'Escolha uma receita para a refeição'
                                  : 'Escolha um ingrediente base para a refeição',
                              style: const TextStyle(
                                color: AppColors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar seletor',
                        onPressed: () => Navigator.pop(sheetContext),
                        icon: const Icon(Icons.close_rounded, size: 22),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        label: Text('Receitas'),
                        icon: Icon(Icons.restaurant_menu_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Ingredientes'),
                        icon: Icon(Icons.kitchen_outlined, size: 16),
                      ),
                    ],
                    selected: {pickerTab},
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: AppColors.surfaceContainer,
                      foregroundColor: AppColors.primary,
                      selectedBackgroundColor: AppColors.primaryContainer,
                      selectedForegroundColor: AppColors.onPrimaryFixed,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    onSelectionChanged: (value) =>
                        update(() => pickerTab = value.first),
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: pickerTab == 0
                          ? 'Buscar receita'
                          : 'Buscar ingrediente',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (value) =>
                        update(() => recipeFilter = value.trim().toLowerCase()),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (pickerTab == 0) {
                        final matches = _repository.recipes
                            .where(
                              (recipe) =>
                                  !recipe.id.startsWith('ing-') &&
                                  recipe.name.toLowerCase().contains(
                                    recipeFilter,
                                  ),
                            )
                            .toList();
                        if (matches.isEmpty) {
                          return const Center(
                            child: Text(
                              'Nenhuma receita encontrada',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: matches.length,
                          separatorBuilder: (_, index) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final recipe = matches[index];
                            final active = selectedId == recipe.id;
                            return Material(
                              color: active
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.12,
                                    )
                                  : AppColors.surfaceContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: active
                                      ? AppColors.primaryContainer
                                      : AppColors.outlineVariant,
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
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
                                subtitle: Text(
                                  '${recipe.calories != null ? '${recipe.calories!.round()} kcal' : ''}'
                                  '${recipe.proteinGrams != null ? ' · ${recipe.proteinGrams!.round()}g P' : ''}'
                                  '${recipe.carbsGrams != null ? ' · ${recipe.carbsGrams!.round()}g C' : ''}'
                                  '${recipe.fatGrams != null ? ' · ${recipe.fatGrams!.round()}g G' : ''}'
                                  ' · ${recipe.ingredients.length} ing',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                leading: Icon(
                                  active
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                                  color: active
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                                selected: active,
                                onTap: () =>
                                    update(() => selectedId = recipe.id),
                              ),
                            );
                          },
                        );
                      } else {
                        final matches = _repository.allIngredients
                            .where(
                              (item) => item.name.toLowerCase().contains(
                                recipeFilter,
                              ),
                            )
                            .toList();
                        if (matches.isEmpty) {
                          return const Center(
                            child: Text(
                              'Nenhum ingrediente encontrado',
                              style: TextStyle(
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: matches.length,
                          separatorBuilder: (_, index) =>
                              const SizedBox(height: 6),
                          itemBuilder: (context, index) {
                            final ing = matches[index];
                            final ingRecipeId =
                                'ing-${ing.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-')}';
                            final active = selectedId == ingRecipeId;
                            return Material(
                              color: active
                                  ? AppColors.primaryContainer.withValues(
                                      alpha: 0.12,
                                    )
                                  : AppColors.surfaceContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: active
                                      ? AppColors.primaryContainer
                                      : AppColors.outlineVariant,
                                ),
                              ),
                              child: ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
                                ),
                                title: Text(
                                  ing.name,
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
                                subtitle: Text(
                                  '${ing.category} · Porção: ${_quantity(ing.defaultQuantity)} ${ing.defaultUnit}'
                                  '${ing.calories != null ? ' · ${ing.calories!.round()} kcal' : ''}'
                                  '${ing.proteinGrams != null ? ' · ${ing.proteinGrams!.round()}g P' : ''}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                leading: Icon(
                                  active
                                      ? Icons.check_circle_rounded
                                      : Icons.circle_outlined,
                                  color: active
                                      ? AppColors.primaryContainer
                                      : AppColors.onSurfaceVariant,
                                ),
                                selected: active,
                                onTap: () async {
                                  final rec = _repository.recipeForIngredient(
                                    ing,
                                  );
                                  await _repository.saveRecipe(rec);
                                  update(() => selectedId = rec.id);
                                },
                              ),
                            );
                          },
                        );
                      }
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceContainer,
                      border: Border(
                        top: BorderSide(color: AppColors.outlineVariant),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selectedId != null) ...[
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
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primaryContainer,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                        Row(
                          children: [
                            const Text(
                              'Porções:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Menos uma porção',
                              onPressed: portions == 1
                                  ? null
                                  : () => update(() => portions--),
                              icon: const Icon(Icons.remove, size: 16),
                            ),
                            SizedBox(
                              width: 32,
                              child: Text(
                                '$portions',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Mais uma porção',
                              onPressed: portions == 20
                                  ? null
                                  : () => update(() => portions++),
                              icon: const Icon(Icons.add, size: 16),
                            ),
                            const Spacer(),
                            if (existing != null)
                              TextButton(
                                onPressed: () => Navigator.pop(sheetContext, (
                                  recipeId: null,
                                  portions: 1,
                                  note: '',
                                )),
                                child: const Text(
                                  'Retirar',
                                  style: TextStyle(color: Colors.redAccent),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        TextFormField(
                          initialValue: note,
                          maxLength: 150,
                          decoration: const InputDecoration(
                            labelText: 'Observação desta refeição (opcional)',
                            hintText:
                                'Ex.: levar marmita, trocar acompanhamento...',
                            isDense: true,
                            counterText: '',
                          ),
                          onChanged: (value) => note = value,
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton.icon(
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
                            ),
                            icon: const Icon(Icons.check, size: 18),
                            label: Text(
                              existing == null ? 'Adicionar' : 'Substituir',
                            ),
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
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => _changeWeek(-1),
              icon: const Icon(Icons.chevron_left_rounded, size: 22),
            ),
            Expanded(
              child: Text(
                '${_dateLabel(start)} — ${_dateLabel(start.add(const Duration(days: 6)))}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Próxima semana',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => _changeWeek(1),
              icon: const Icon(Icons.chevron_right_rounded, size: 22),
            ),
            IconButton(
              tooltip: 'Hoje',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: () => setState(() => _selectedDay = DateTime.now()),
              icon: const Icon(Icons.today_rounded, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                label: Text('Semana'),
                icon: Icon(Icons.view_agenda_outlined, size: 16),
              ),
              ButtonSegment(
                value: false,
                label: Text('Dia'),
                icon: Icon(Icons.today_outlined, size: 16),
              ),
            ],
            selected: {_showWeeklyOverview},
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              backgroundColor: AppColors.surfaceContainer,
              selectedBackgroundColor: AppColors.primaryContainer,
              selectedForegroundColor: AppColors.onPrimaryFixed,
              foregroundColor: AppColors.onSurfaceVariant,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(vertical: 4),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            onSelectionChanged: (value) =>
                setState(() => _showWeeklyOverview = value.first),
          ),
        ),
        if (showDayStrip) ...[
          const SizedBox(height: 8),
          Row(
            children: List.generate(7, (index) {
              final date = start.add(Duration(days: index));
              final active = mealDateKey(date) == mealDateKey(_selectedDay);
              final dayCount = MealSlot.values
                  .where((slot) => _repository.mealFor(date, slot) != null)
                  .length;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => setState(() {
                      _selectedDay = date;
                      _showWeeklyOverview = false;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: active
                            ? AppColors.primaryContainer
                            : AppColors.surfaceContainer,
                      ),
                      child: Column(
                        children: [
                          Text(
                            names[index],
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: active
                                  ? AppColors.onPrimaryFixed
                                  : AppColors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${date.day}',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: active
                                  ? AppColors.onPrimaryFixed
                                  : AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: dayCount == 0
                                  ? Colors.transparent
                                  : (active
                                        ? AppColors.onPrimaryFixed
                                        : AppColors.primaryContainer),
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

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: recipe == null
              ? AppColors.outlineVariant.withValues(alpha: 0.25)
              : AppColors.primaryContainer.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _chooseMeal(slot),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      icon,
                      color: AppColors.primaryContainer,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slot.label.toUpperCase(),
                          style: TextStyle(
                            color: AppColors.onSurfaceVariant.withValues(
                              alpha: 0.85,
                            ),
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          recipe?.name ?? 'Escolher receita',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: recipe == null
                                ? AppColors.onSurfaceVariant
                                : AppColors.primary,
                          ),
                        ),
                        if (meal != null && recipe != null)
                          Text(
                            '${meal.portions} ${meal.portions == 1 ? 'porção' : 'porções'} · '
                            '${recipe.preparationMinutes} min',
                            style: const TextStyle(
                              color: AppColors.onSurfaceVariant,
                              fontSize: 12,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: recipe == null
                          ? AppColors.surfaceContainerHigh
                          : AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      recipe == null
                          ? Icons.add_rounded
                          : Icons.swap_horiz_rounded,
                      color: recipe == null
                          ? AppColors.primaryContainer
                          : AppColors.onPrimaryFixed,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (recipe == null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'Toque no card para planejar esta refeição.',
                style: TextStyle(
                  color: AppColors.onSurfaceVariant.withValues(alpha: 0.75),
                  fontSize: 12,
                ),
              ),
            )
          else ...[
            if (recipe.calories != null ||
                recipe.proteinGrams != null ||
                recipe.carbsGrams != null ||
                recipe.fatGrams != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (recipe.calories != null)
                    _mealMacroChip(
                      '${_quantity(recipe.calories! * meal!.portions)} kcal',
                      AppColors.primaryContainer,
                    ),
                  if (recipe.proteinGrams != null)
                    _mealMacroChip(
                      'P ${_quantity(recipe.proteinGrams! * meal!.portions)} g',
                      AppColors.onSurfaceVariant,
                    ),
                  if (recipe.carbsGrams != null)
                    _mealMacroChip(
                      'C ${_quantity(recipe.carbsGrams! * meal!.portions)} g',
                      AppColors.onSurfaceVariant,
                    ),
                  if (recipe.fatGrams != null)
                    _mealMacroChip(
                      'G ${_quantity(recipe.fatGrams! * meal!.portions)} g',
                      AppColors.onSurfaceVariant,
                    ),
                ],
              ),
            ],
            if (recipe.ingredients.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Ingredientes para ${meal!.portions} '
                '${meal.portions == 1 ? 'porção' : 'porções'}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              for (final ingredient in recipe.ingredients)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Text(
                    '• ${_quantity(ingredient.quantity * meal.portions / (recipe.servings > 0 ? recipe.servings : 1))} '
                    '${ingredient.unit} de ${ingredient.name}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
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
            if (meal != null && meal.note.isNotEmpty) ...[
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
                  label: const Text('Ver receita'),
                ),
                TextButton.icon(
                  onPressed: () => _chooseMeal(slot),
                  icon: const Icon(Icons.edit_note_outlined, size: 19),
                  label: Text(
                    meal != null && meal.note.isNotEmpty
                        ? 'Editar observação'
                        : 'Adicionar observação',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _mealMacroChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color == AppColors.primaryContainer
            ? AppColors.primaryContainer.withValues(alpha: 0.18)
            : AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color == AppColors.primaryContainer
              ? AppColors.primaryContainer.withValues(alpha: 0.35)
              : AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color == AppColors.primaryContainer
              ? AppColors.primaryContainer
              : AppColors.onSurfaceVariant,
          fontFamily: 'JetBrains Mono',
        ),
      ),
    );
  }

  Widget _dailyNutritionSummary() {
    final count = MealSlot.values
        .where((slot) => _repository.mealFor(_selectedDay, slot) != null)
        .length;
    final totals = _repository.dayNutritionTotals(_selectedDay);
    final profile = _repository.profile;
    final targets = profile == null
        ? null
        : NutritionTargets.fromProfile(profile);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.outlineVariant.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _dateLabel(_selectedDay),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count de 4 refeições planejadas',
                      style: const TextStyle(
                        color: AppColors.onSurfaceVariant,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (targets != null) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          size: 16,
                          color: AppColors.primaryContainer,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          '${totals.calories.round()} / ${targets.calories} kcal',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Builder(
                      builder: (context) {
                        final diff = targets.calories - totals.calories.round();
                        if (diff > 0) {
                          return Text(
                            'Faltam $diff kcal',
                            style: const TextStyle(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          );
                        } else if (diff < 0) {
                          return Text(
                            '+${-diff} kcal acima',
                            style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          );
                        } else {
                          return const Text(
                            'Meta atingida',
                            style: TextStyle(
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ] else ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${totals.calories.round()} kcal',
                      style: const TextStyle(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () => setState(() => _section = 0),
                      child: const Text(
                        'Definir metas no perfil',
                        style: TextStyle(
                          color: AppColors.onSurfaceVariant,
                          fontSize: 11,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: targets != null && targets.calories > 0
                  ? (totals.calories / targets.calories).clamp(0.0, 1.0)
                  : (count / 4.0).clamp(0.0, 1.0),
              minHeight: 5,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: const AlwaysStoppedAnimation(
                AppColors.primaryContainer,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (targets != null)
            Row(
              children: [
                Expanded(
                  child: _macroMiniCard(
                    label: 'Proteína',
                    current: totals.protein.round(),
                    target: targets.proteinGrams,
                    unit: 'g',
                    color: const Color(0xFF5E9CFF),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _macroMiniCard(
                    label: 'Carboidratos',
                    current: totals.carbs.round(),
                    target: targets.carbsGrams,
                    unit: 'g',
                    color: const Color(0xFFFFB347),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _macroMiniCard(
                    label: 'Gorduras',
                    current: totals.fat.round(),
                    target: targets.fatGrams,
                    unit: 'g',
                    color: const Color(0xFF48CFAD),
                  ),
                ),
              ],
            )
          else if (totals.protein > 0 || totals.carbs > 0 || totals.fat > 0)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text(
                    'P: ${totals.protein.round()}g',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'C: ${totals.carbs.round()}g',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'G: ${totals.fat.round()}g',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _macroMiniCard({
    required String label,
    required int current,
    required int target,
    required String unit,
    required Color color,
  }) {
    final diff = target - current;
    final progress = target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: color),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            '$current/$target$unit',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            diff > 0
                ? 'Falta $diff$unit'
                : (diff < 0 ? '+${-diff}$unit' : 'Meta OK'),
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: diff > 0
                  ? color
                  : (diff < 0 ? Colors.amber : AppColors.primaryContainer),
            ),
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 3,
              backgroundColor: AppColors.surfaceContainer,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _weekPicker(showDayStrip: !_showWeeklyOverview),
        const SizedBox(height: 12),
        if (_showWeeklyOverview)
          _weeklyOverview()
        else ...[
          _dailyNutritionSummary(),
          const SizedBox(height: 10),
          for (final slot in MealSlot.values) _mealCard(slot),
        ],
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _copyPreviousWeek,
              icon: const Icon(Icons.content_copy_outlined, size: 16),
              label: const Text('Repetir semana anterior'),
            ),
            OutlinedButton.icon(
              onPressed: () => setState(() => _tab = 3),
              icon: const Icon(Icons.shopping_basket_outlined, size: 16),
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
    final dayTotals = _repository.dayNutritionTotals(day);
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
                if (dayTotals.calories > 0) ...[
                  Text(
                    '${dayTotals.calories.round()} kcal · ${dayTotals.protein.round()}g P',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  '$planned/4',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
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
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: planned / 4,
                minHeight: 5,
                backgroundColor: AppColors.surfaceContainerHigh,
                valueColor: const AlwaysStoppedAnimation(
                  AppColors.primaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 2),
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
    final available = _repository.recipes
        .where((recipe) => !recipe.id.startsWith('ing-'))
        .toList();
    final recipes = available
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
                '${available.length} receitas disponíveis',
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
        const SizedBox(height: 12),
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar receitas',
          ),
        ),
        if (recipes.isEmpty)
          _emptyMessage(
            available.isEmpty
                ? 'Crie sua primeira receita com ingredientes e modo de preparo.'
                : 'Nenhuma receita encontrada.',
          ),
        for (final recipe in recipes)
          Card(
            color: AppColors.surfaceContainer,
            margin: const EdgeInsets.only(top: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.only(
                left: 16,
                right: 6,
                top: 6,
                bottom: 6,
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

  Widget _buildIngredients() {
    final all = _repository.allIngredients;
    final filtered = all.where((item) {
      final matchesQuery = item.name.toLowerCase().contains(
        _ingredientQuery.toLowerCase(),
      );
      final matchesCategory =
          _selectedIngredientCategory == 'Todos' ||
          item.category == _selectedIngredientCategory;
      return matchesQuery && matchesCategory;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${all.length} ingredientes cadastrados',
                style: const TextStyle(color: AppColors.onSurfaceVariant),
              ),
            ),
            FilledButton.icon(
              onPressed: () => _openIngredientEditor(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
              ),
              icon: const Icon(Icons.add),
              label: const Text('Novo ingrediente'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (value) => setState(() => _ingredientQuery = value.trim()),
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Buscar ingrediente (ex: arroz, feijão, frango)',
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final cat in [
                'Todos',
                'Frango e proteínas',
                'Grãos e massas',
                'Hortifruti',
                'Outros itens',
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(cat),
                    selected: _selectedIngredientCategory == cat,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedIngredientCategory = cat);
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (filtered.isEmpty) _emptyMessage('Nenhum ingrediente encontrado.'),
        for (final item in filtered)
          Card(
            color: AppColors.surfaceContainer,
            margin: const EdgeInsets.only(top: 8),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 4,
              ),
              leading: CircleAvatar(
                backgroundColor: AppColors.surfaceContainerHighest,
                child: Icon(
                  _ingredientIcon(item),
                  color: AppColors.primaryContainer,
                  size: 20,
                ),
              ),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (item.isCustom)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.2,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Personalizado',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryContainer,
                        ),
                      ),
                    ),
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 3),
                  Text(
                    '${item.category} · Porção: ${_quantity(item.defaultQuantity)} ${item.defaultUnit}'
                    '${item.calories != null ? ' · ${item.calories!.round()} kcal' : ''}'
                    '${item.proteinGrams != null ? ' · ${item.proteinGrams!.round()}g P' : ''}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final count = _repository.recipes
                          .where(
                            (r) =>
                                !r.id.startsWith('ing-') &&
                                r.ingredients.any(
                                  (i) =>
                                      i.name.trim().toLowerCase() ==
                                      item.name.trim().toLowerCase(),
                                ),
                          )
                          .length;
                      if (count > 0) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Usado em $count ${count == 1 ? 'receita' : 'receitas'}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.primaryContainer,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
              trailing: item.isCustom
                  ? PopupMenuButton<String>(
                      tooltip: 'Ações',
                      onSelected: (action) {
                        if (action == 'edit') _openIngredientEditor(item);
                        if (action == 'delete') _deleteIngredient(item);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Editar')),
                        PopupMenuItem(value: 'delete', child: Text('Excluir')),
                      ],
                    )
                  : null,
            ),
          ),
      ],
    );
  }

  Future<void> _openIngredientEditor([IngredientItem? item]) async {
    final nameController = TextEditingController(text: item?.name ?? '');
    String category = item?.category ?? 'Outros itens';
    final quantityController = TextEditingController(
      text: item != null ? _quantity(item.defaultQuantity) : '100',
    );
    String unit = item?.defaultUnit ?? 'g';
    final caloriesController = TextEditingController(
      text: item?.calories != null ? _quantity(item!.calories!) : '',
    );
    final proteinController = TextEditingController(
      text: item?.proteinGrams != null ? _quantity(item!.proteinGrams!) : '',
    );
    final carbsController = TextEditingController(
      text: item?.carbsGrams != null ? _quantity(item!.carbsGrams!) : '',
    );
    final fatController = TextEditingController(
      text: item?.fatGrams != null ? _quantity(item!.fatGrams!) : '',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          title: Text(item == null ? 'Novo ingrediente' : 'Editar ingrediente'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Nome do ingrediente *',
                    hintText: 'Ex: Arroz negro, Patinho',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue:
                      [
                        'Frango e proteínas',
                        'Grãos e massas',
                        'Hortifruti',
                        'Outros itens',
                      ].contains(category)
                      ? category
                      : 'Outros itens',
                  decoration: const InputDecoration(labelText: 'Categoria'),
                  items: const [
                    DropdownMenuItem(
                      value: 'Frango e proteínas',
                      child: Text('Frango e proteínas'),
                    ),
                    DropdownMenuItem(
                      value: 'Grãos e massas',
                      child: Text('Grãos e massas'),
                    ),
                    DropdownMenuItem(
                      value: 'Hortifruti',
                      child: Text('Hortifruti'),
                    ),
                    DropdownMenuItem(
                      value: 'Outros itens',
                      child: Text('Outros itens'),
                    ),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => category = val);
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: quantityController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Porção padrão',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: DropdownButtonFormField<String>(
                        initialValue: ['g', 'ml', 'un'].contains(unit)
                            ? unit
                            : 'g',
                        decoration: const InputDecoration(labelText: 'Unidade'),
                        items: const [
                          DropdownMenuItem(value: 'g', child: Text('g')),
                          DropdownMenuItem(value: 'ml', child: Text('ml')),
                          DropdownMenuItem(value: 'un', child: Text('un')),
                        ],
                        onChanged: (val) {
                          if (val != null) setDialogState(() => unit = val);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Valores nutricionais da porção (opcional):',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: caloriesController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Calorias (kcal)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: proteinController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Proteína (g)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: carbsController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Carboidratos (g)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Gorduras (g)',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                final qty =
                    double.tryParse(
                      quantityController.text.replaceAll(',', '.'),
                    ) ??
                    100;
                final cals = double.tryParse(
                  caloriesController.text.replaceAll(',', '.'),
                );
                final prot = double.tryParse(
                  proteinController.text.replaceAll(',', '.'),
                );
                final carbs = double.tryParse(
                  carbsController.text.replaceAll(',', '.'),
                );
                final fat = double.tryParse(
                  fatController.text.replaceAll(',', '.'),
                );

                final newItem = IngredientItem(
                  name: name,
                  category: category,
                  defaultUnit: unit,
                  defaultQuantity: qty,
                  calories: cals,
                  proteinGrams: prot,
                  carbsGrams: carbs,
                  fatGrams: fat,
                  isCustom: true,
                );
                await _repository.saveCustomIngredient(newItem);
                if (dialogCtx.mounted) Navigator.pop(dialogCtx, true);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && mounted) setState(() {});
  }

  Future<void> _deleteIngredient(IngredientItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerHigh,
        title: Text('Excluir ${item.name}?'),
        content: const Text(
          'Este ingrediente personalizado será removido da lista.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _repository.deleteCustomIngredient(item.name);
      if (mounted) setState(() {});
    }
  }

  IconData _ingredientIcon(IngredientItem item) {
    final cat = item.category.toLowerCase();
    if (cat.contains('frango') || cat.contains('proteína')) {
      return Icons.egg_alt_outlined;
    }
    if (cat.contains('grão') || cat.contains('massa')) {
      return Icons.grain_outlined;
    }
    if (cat.contains('hortifruti')) {
      return Icons.eco_outlined;
    }
    return Icons.kitchen_outlined;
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
              visualDensity: VisualDensity.compact,
              onPressed: () => _changeWeek(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                'Compras · ${_dateLabel(_weekStart)} a ${_dateLabel(_weekStart.add(const Duration(days: 6)))}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => _changeWeek(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (list.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.outlineVariant.withValues(alpha: 0.2),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.15,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: AppColors.primaryContainer,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Lista de compras da semana',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${list.length} itens a providenciar',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$checkedCount de ${list.length} itens',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: list.isNotEmpty
                        ? (checkedCount / list.length).clamp(0.0, 1.0)
                        : 0.0,
                    minHeight: 5,
                    backgroundColor: AppColors.surfaceContainerHigh,
                    valueColor: const AlwaysStoppedAnimation(
                      AppColors.primaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Text(
          '$plannedDays de 7 dias com refeições escolhidas',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          plannedDays < 7
              ? 'A lista soma somente as receitas escolhidas na semana. Complete os outros dias do Cardápio para ver a compra semanal inteira.'
              : 'Total da semana calculado pelas receitas e porções do Cardápio.',
          style: const TextStyle(
            color: AppColors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          _emptyMessage(
            'Planeje refeições no cardápio para montar sua lista de compras.',
          ),
        if (list.isNotEmpty) ...[
          Text(
            '$checkedCount de ${list.length} itens marcados',
            style: const TextStyle(color: AppColors.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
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
                    title: Text(
                      item.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration:
                            checked.contains(_repository.shoppingItemKey(item))
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      _shoppingAmount(item),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryContainer,
                      ),
                    ),
                  ),
                ),
            ],
          ],
          const SizedBox(height: 12),
          const Text(
            'Pesos somados conforme as porções. Arroz, feijão e macarrão cozidos são convertidos para peso cru aproximado na compra (arroz e macarrão ÷ 3; feijão ÷ 2,5). Frango com osso inclui o peso do osso.',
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Nutrição',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                ),
                const ProfileAvatarButton(),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Metas')),
                ButtonSegment(value: 1, label: Text('Planejar')),
              ],
              selected: {_section},
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                backgroundColor: AppColors.surfaceContainer,
                foregroundColor: AppColors.primary,
                selectedBackgroundColor: AppColors.primaryContainer,
                selectedForegroundColor: AppColors.onPrimaryFixed,
                side: BorderSide.none,
              ),
              onSelectionChanged: (value) =>
                  setState(() => _section = value.first),
            ),
            const SizedBox(height: 10),
            if (_section == 0)
              NutritionGoalsView(
                key: ValueKey(AppDataService.dataRevision.value),
              ),
            if (_section == 1) ...[
              Row(
                children: [
                  for (final (index, label) in [
                    (0, 'Cardápio'),
                    (1, 'Receitas'),
                    (2, 'Ingredientes'),
                    (3, 'Compras'),
                  ])
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => setState(() => _tab = index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _tab == index
                                    ? AppColors.primaryContainer
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: _tab == index
                                  ? AppColors.primary
                                  : AppColors.onSurfaceVariant,
                              fontWeight: _tab == index
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (_tab == 0)
                _buildCalendar()
              else if (_tab == 1)
                _buildRecipes()
              else if (_tab == 2)
                _buildIngredients()
              else
                _buildShoppingList(),
            ],
          ],
        ),
      ),
    );
  }
}
