import 'package:flutter/material.dart';

import '../../models/nutrition.dart';
import '../../repositories/nutrition_repository.dart';
import '../../theme/app_theme.dart';

class RecipeEditorScreen extends StatefulWidget {
  final MealRecipe? recipe;
  const RecipeEditorScreen({super.key, this.recipe});

  @override
  State<RecipeEditorScreen> createState() => _RecipeEditorScreenState();
}

class _RecipeIngredientDraft {
  final IngredientItem item;
  final TextEditingController amountController;

  _RecipeIngredientDraft({required this.item, required double initialAmount})
    : amountController = TextEditingController(text: _formatQty(initialAmount));

  static String _formatQty(double qty) {
    if (qty == qty.roundToDouble()) return qty.toInt().toString();
    return qty
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  void dispose() {
    amountController.dispose();
  }
}

class _RecipeEditorScreenState extends State<RecipeEditorScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _instructions;
  late final TextEditingController _servings;
  late final TextEditingController _minutes;
  late final TextEditingController _calories;
  late final TextEditingController _protein;
  late final TextEditingController _carbs;
  late final TextEditingController _fat;
  final List<_RecipeIngredientDraft> _ingredients = [];
  bool _saving = false;
  bool _manualNutritionOverride = false;

  @override
  void initState() {
    super.initState();
    final recipe = widget.recipe;
    _name = TextEditingController(text: recipe?.name ?? '');
    _instructions = TextEditingController(text: recipe?.instructions ?? '');
    _servings = TextEditingController(text: '${recipe?.servings ?? 2}');
    _minutes = TextEditingController(
      text: '${recipe?.preparationMinutes ?? 20}',
    );
    _calories = TextEditingController(text: recipe?.calories?.toString() ?? '');
    _protein = TextEditingController(
      text: recipe?.proteinGrams?.toString() ?? '',
    );
    _carbs = TextEditingController(text: recipe?.carbsGrams?.toString() ?? '');
    _fat = TextEditingController(text: recipe?.fatGrams?.toString() ?? '');

    // Resolve ingredients from repository
    final repo = NutritionRepository();
    if (recipe != null) {
      for (final ing in recipe.ingredients) {
        final existingItem =
            repo.findIngredient(ing.name) ??
            IngredientItem(
              name: ing.name,
              category: NutritionRepository.detectCategory(ing.name),
              defaultUnit: ing.unit,
              defaultQuantity: ing.quantity,
            );
        _ingredients.add(
          _RecipeIngredientDraft(
            item: existingItem,
            initialAmount: ing.quantity,
          ),
        );
      }
    }

    _servings.addListener(_recalculateNutrition);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (recipe == null ||
          (recipe.calories == null && recipe.proteinGrams == null)) {
        _recalculateNutrition();
      }
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
    _servings.removeListener(_recalculateNutrition);
    _servings.dispose();
    _minutes.dispose();
    _calories.dispose();
    _protein.dispose();
    _carbs.dispose();
    _fat.dispose();
    for (final ingredient in _ingredients) {
      ingredient.dispose();
    }
    super.dispose();
  }

  double? _number(String input) =>
      double.tryParse(input.trim().replaceAll(',', '.'));

  void _recalculateNutrition() {
    if (_manualNutritionOverride) return;

    double totalCals = 0;
    double totalProt = 0;
    double totalCarbs = 0;
    double totalFat = 0;
    bool hasAnyNutrient = false;

    for (final draft in _ingredients) {
      final qty = _number(draft.amountController.text) ?? 0;
      final item = draft.item;
      if (qty > 0 && item.defaultQuantity > 0) {
        final ratio = qty / item.defaultQuantity;
        if (item.calories != null) {
          totalCals += item.calories! * ratio;
          hasAnyNutrient = true;
        }
        if (item.proteinGrams != null) {
          totalProt += item.proteinGrams! * ratio;
          hasAnyNutrient = true;
        }
        if (item.carbsGrams != null) {
          totalCarbs += item.carbsGrams! * ratio;
          hasAnyNutrient = true;
        }
        if (item.fatGrams != null) {
          totalFat += item.fatGrams! * ratio;
          hasAnyNutrient = true;
        }
      }
    }

    final servings = int.tryParse(_servings.text.trim()) ?? 1;
    final validServings = servings > 0 ? servings : 1;

    if (hasAnyNutrient) {
      final calsPerServing = totalCals / validServings;
      final protPerServing = totalProt / validServings;
      final carbsPerServing = totalCarbs / validServings;
      final fatPerServing = totalFat / validServings;

      _calories.text = calsPerServing.round().toString();
      _protein.text = protPerServing
          .toStringAsFixed(1)
          .replaceFirst(RegExp(r'\.0$'), '');
      _carbs.text = carbsPerServing
          .toStringAsFixed(1)
          .replaceFirst(RegExp(r'\.0$'), '');
      _fat.text = fatPerServing
          .toStringAsFixed(1)
          .replaceFirst(RegExp(r'\.0$'), '');
    } else if (_ingredients.isEmpty) {
      _calories.clear();
      _protein.clear();
      _carbs.clear();
      _fat.clear();
    }

    if (mounted) setState(() {});
  }

  Future<void> _openIngredientPicker() async {
    final repo = NutritionRepository();
    final chosen = await showModalBottomSheet<IngredientItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerHigh,
      showDragHandle: true,
      builder: (sheetCtx) {
        String filter = '';
        String selectedCategory = 'Todos';
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final all = repo.allIngredients;
            final categories = [
              'Todos',
              'Frango e proteínas',
              'Grãos e massas',
              'Hortifruti',
              'Outros itens',
            ];
            final matches = all.where((item) {
              if (selectedCategory != 'Todos' &&
                  item.category != selectedCategory) {
                return false;
              }
              if (filter.isNotEmpty &&
                  !item.name.toLowerCase().contains(filter.toLowerCase())) {
                return false;
              }
              return true;
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.kitchen_outlined,
                            color: AppColors.primaryContainer,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Selecionar ingrediente pré-cadastrado',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: TextField(
                        decoration: const InputDecoration(
                          hintText: 'Buscar ingrediente...',
                          prefixIcon: Icon(Icons.search),
                          isDense: true,
                        ),
                        onChanged: (val) => setSheetState(() => filter = val),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          for (final cat in categories)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: Text(cat),
                                selected: selectedCategory == cat,
                                onSelected: (_) =>
                                    setSheetState(() => selectedCategory = cat),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Flexible(
                      child: matches.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text(
                                      'Nenhum ingrediente pré-cadastrado encontrado.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    FilledButton.icon(
                                      onPressed: () async {
                                        final created =
                                            await _createNewIngredientInline(
                                              initialName: filter,
                                            );
                                        if (created != null && ctx.mounted) {
                                          Navigator.pop(sheetCtx, created);
                                        }
                                      },
                                      icon: const Icon(Icons.add),
                                      label: const Text(
                                        'Cadastrar este ingrediente',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.builder(
                              shrinkWrap: true,
                              itemCount: matches.length,
                              itemBuilder: (ctx, index) {
                                final ing = matches[index];
                                return ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        AppColors.surfaceContainerHighest,
                                    child: Icon(
                                      _iconFor(ing),
                                      color: AppColors.primaryContainer,
                                      size: 18,
                                    ),
                                  ),
                                  title: Text(
                                    ing.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${ing.category} · Porção: ${_RecipeIngredientDraft._formatQty(ing.defaultQuantity)} ${ing.defaultUnit}'
                                    '${ing.calories != null ? ' · ${ing.calories!.round()} kcal' : ''}'
                                    '${ing.proteinGrams != null ? ' · ${ing.proteinGrams!.round()}g P' : ''}',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  trailing: const Icon(
                                    Icons.add_circle_outline,
                                  ),
                                  onTap: () => Navigator.pop(sheetCtx, ing),
                                );
                              },
                            ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final created = await _createNewIngredientInline();
                            if (created != null && ctx.mounted) {
                              Navigator.pop(sheetCtx, created);
                            }
                          },
                          icon: const Icon(Icons.add),
                          label: const Text(
                            'Cadastrar novo ingrediente personalizado',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (chosen != null) {
      setState(() {
        _ingredients.add(
          _RecipeIngredientDraft(
            item: chosen,
            initialAmount: chosen.defaultQuantity,
          ),
        );
      });
      _recalculateNutrition();
    }
  }

  Future<IngredientItem?> _createNewIngredientInline({
    String? initialName,
  }) async {
    final nameCtrl = TextEditingController(text: initialName ?? '');
    final qtyCtrl = TextEditingController(text: '100');
    final calCtrl = TextEditingController();
    final protCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final fatCtrl = TextEditingController();
    String category = 'Frango e proteínas';
    String unit = 'g';

    final created = await showDialog<IngredientItem>(
      context: context,
      builder: (dlgCtx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          backgroundColor: AppColors.surfaceContainerHigh,
          title: const Text('Novo ingrediente'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nome do ingrediente *',
                    hintText: 'Ex: Patinho moído, Tapioca',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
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
                  onChanged: (v) {
                    if (v != null) setDlgState(() => category = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Porção base',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: DropdownButtonFormField<String>(
                        initialValue: unit,
                        decoration: const InputDecoration(labelText: 'Unidade'),
                        items: const [
                          DropdownMenuItem(value: 'g', child: Text('g')),
                          DropdownMenuItem(value: 'ml', child: Text('ml')),
                          DropdownMenuItem(value: 'un', child: Text('un')),
                        ],
                        onChanged: (v) {
                          if (v != null) setDlgState(() => unit = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: calCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'kcal'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: protCtrl,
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
                        controller: carbsCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Carbo (g)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Gordura (g)',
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
              onPressed: () => Navigator.pop(dlgCtx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final newItem = IngredientItem(
                  name: name,
                  category: category,
                  defaultUnit: unit,
                  defaultQuantity: _number(qtyCtrl.text) ?? 100,
                  calories: _number(calCtrl.text),
                  proteinGrams: _number(protCtrl.text),
                  carbsGrams: _number(carbsCtrl.text),
                  fatGrams: _number(fatCtrl.text),
                  isCustom: true,
                );
                await NutritionRepository().saveCustomIngredient(newItem);
                if (dlgCtx.mounted) Navigator.pop(dlgCtx, newItem);
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );

    return created;
  }

  IconData _iconFor(IngredientItem item) {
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

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
    if (_ingredients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adicione pelo menos um ingrediente à receita.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final recipe = MealRecipe(
        id:
            widget.recipe?.id ??
            DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        instructions: _instructions.text.trim(),
        servings: int.parse(_servings.text.trim()),
        preparationMinutes: int.parse(_minutes.text.trim()),
        calories: _optionalNumber(_calories),
        proteinGrams: _optionalNumber(_protein),
        carbsGrams: _optionalNumber(_carbs),
        fatGrams: _optionalNumber(_fat),
        ingredients: _ingredients
            .map(
              (draft) => RecipeIngredient(
                name: draft.item.name,
                quantity:
                    _number(draft.amountController.text) ??
                    draft.item.defaultQuantity,
                unit: draft.item.defaultUnit,
              ),
            )
            .toList(),
      );
      await NutritionRepository().saveRecipe(recipe);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível salvar a receita: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  double? _optionalNumber(TextEditingController controller) =>
      controller.text.trim().isEmpty ? null : _number(controller.text);

  Widget _nutritionField(TextEditingController controller, String label) =>
      TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) {
          _manualNutritionOverride = true;
          setState(() {});
        },
        validator: (value) {
          if (value == null || value.trim().isEmpty) return null;
          final number = _number(value);
          return number == null ||
                  !number.isFinite ||
                  number < 0 ||
                  number > 10000
              ? 'Use um valor válido'
              : null;
        },
      );

  @override
  Widget build(BuildContext context) {
    final servings = int.tryParse(_servings.text.trim()) ?? 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.recipe == null ? 'Nova receita' : 'Editar receita'),
        backgroundColor: AppColors.background,
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
          children: [
            TextFormField(
              controller: _name,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Nome da receita',
                hintText: 'Ex: Frango com batata doce assada',
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Informe um nome'
                  : null,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _servings,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Rendimento (porções)',
                    ),
                    validator: (value) {
                      final amount = int.tryParse(value?.trim() ?? '');
                      return amount == null || amount < 1 || amount > 100
                          ? 'De 1 a 100'
                          : null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _minutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Preparo (min)',
                    ),
                    validator: (value) {
                      final amount = int.tryParse(value?.trim() ?? '');
                      return amount == null || amount < 0 || amount > 1440
                          ? 'De 0 a 1440'
                          : null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // INGREDIENTES SECTION
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'INGREDIENTES DA RECEITA',
                        style: TextStyle(
                          fontSize: 14,
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Selecione os ingredientes pré-cadastrados (${_ingredients.length})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _openIngredientPicker,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (_ingredients.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 24,
                  horizontal: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outlineVariant),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.kitchen_outlined,
                        size: 36,
                        color: AppColors.primaryContainer,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Nenhum ingrediente adicionado',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Toque em "Adicionar" para selecionar ingredientes pré-cadastrados. Os nutrientes serão calculados automaticamente.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _openIngredientPicker,
                        icon: const Icon(Icons.add),
                        label: const Text('Selecionar ingredientes'),
                      ),
                    ],
                  ),
                ),
              ),

            for (var i = 0; i < _ingredients.length; i++) ...[
              Builder(
                builder: (context) {
                  final draft = _ingredients[i];
                  final item = draft.item;
                  final qty = _number(draft.amountController.text) ?? 0;
                  final ratio = item.defaultQuantity > 0
                      ? (qty / item.defaultQuantity)
                      : 1.0;
                  final cals = item.calories != null
                      ? (item.calories! * ratio).round()
                      : null;
                  final prot = item.proteinGrams != null
                      ? (item.proteinGrams! * ratio)
                            .toStringAsFixed(1)
                            .replaceFirst(RegExp(r'\.0$'), '')
                      : null;

                  return Container(
                    key: ValueKey(draft),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor:
                                  AppColors.surfaceContainerHighest,
                              child: Icon(
                                _iconFor(item),
                                color: AppColors.primaryContainer,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  Text(
                                    '${item.category}'
                                    '${cals != null ? ' · $cals kcal' : ''}'
                                    '${prot != null ? ' · ${prot}g P' : ''}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remover ingrediente',
                              icon: const Icon(Icons.close, size: 20),
                              onPressed: () {
                                final removed = _ingredients.removeAt(i);
                                removed.dispose();
                                _recalculateNutrition();
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                controller: draft.amountController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: InputDecoration(
                                  labelText: 'Quantidade (${item.defaultUnit})',
                                  isDense: true,
                                ),
                                onChanged: (_) => _recalculateNutrition(),
                                validator: (val) {
                                  final num = _number(val ?? '');
                                  return num == null || num <= 0
                                      ? 'Qtd > 0'
                                      : null;
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 1,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.defaultUnit,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],

            const SizedBox(height: 16),

            // NUTRITION CARD (AUTOMATICALLY CALCULATED)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primaryContainer.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_awesome,
                        size: 18,
                        color: AppColors.primaryContainer,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'NUTRIÇÃO POR PORÇÃO',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Text(
                        'Total ÷ $servings ${servings == 1 ? 'porção' : 'porções'}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _macroBadge(
                          'Calorias',
                          '${_calories.text.isEmpty ? '0' : _calories.text} kcal',
                          Icons.local_fire_department_outlined,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _macroBadge(
                          'Proteína',
                          '${_protein.text.isEmpty ? '0' : _protein.text}g',
                          Icons.fitness_center_outlined,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _macroBadge(
                          'Carbo',
                          '${_carbs.text.isEmpty ? '0' : _carbs.text}g',
                          Icons.grain_outlined,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _macroBadge(
                          'Gordura',
                          '${_fat.text.isEmpty ? '0' : _fat.text}g',
                          Icons.water_drop_outlined,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => setState(
                      () =>
                          _manualNutritionOverride = !_manualNutritionOverride,
                    ),
                    icon: Icon(
                      _manualNutritionOverride
                          ? Icons.expand_less
                          : Icons.edit_note,
                      size: 16,
                    ),
                    label: Text(
                      _manualNutritionOverride
                          ? 'Ocultar ajuste manual de macros'
                          : 'Ajustar valores nutricionais manualmente',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  if (_manualNutritionOverride) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _nutritionField(_calories, 'kcal')),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _nutritionField(_protein, 'Proteína (g)'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _nutritionField(_carbs, 'Carbo (g)')),
                        const SizedBox(width: 8),
                        Expanded(child: _nutritionField(_fat, 'Gordura (g)')),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),
            TextFormField(
              controller: _instructions,
              maxLines: 5,
              maxLength: 4000,
              decoration: const InputDecoration(
                labelText: 'Modo de preparo (opcional)',
                hintText: 'Descreva o passo a passo da receita...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryFixed,
                padding: const EdgeInsets.symmetric(vertical: 18),
              ),
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(_saving ? 'Salvando...' : 'Salvar receita'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _macroBadge(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    decoration: BoxDecoration(
      color: AppColors.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      children: [
        Icon(icon, size: 16, color: AppColors.primaryContainer),
        const SizedBox(height: 2),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
