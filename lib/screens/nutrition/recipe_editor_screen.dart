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

class _IngredientDraft {
  final name = TextEditingController();
  final amount = TextEditingController();
  final unit = TextEditingController(text: 'g');

  _IngredientDraft([RecipeIngredient? value]) {
    if (value != null) {
      name.text = value.name;
      amount.text = value.quantity.toString();
      unit.text = value.unit;
    }
  }

  void dispose() {
    name.dispose();
    amount.dispose();
    unit.dispose();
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
  late final List<_IngredientDraft> _ingredients;
  bool _saving = false;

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
    _ingredients = recipe?.ingredients.map(_IngredientDraft.new).toList() ?? [];
    if (_ingredients.isEmpty) _ingredients.add(_IngredientDraft());
  }

  @override
  void dispose() {
    _name.dispose();
    _instructions.dispose();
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

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _saving) return;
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
              (item) => RecipeIngredient(
                name: item.name.text.trim(),
                quantity: _number(item.amount.text)!,
                unit: item.unit.text.trim(),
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
              decoration: const InputDecoration(labelText: 'Nome da receita'),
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
            const SizedBox(height: 22),
            const Text(
              'NUTRIÇÃO POR PORÇÃO (OPCIONAL)',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Informe valores por porção; o cardápio multiplica pela quantidade planejada. Pesos crus/cozidos devem ser consistentes.',
              style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _nutritionField(_calories, 'kcal')),
                const SizedBox(width: 8),
                Expanded(child: _nutritionField(_protein, 'Proteína (g)')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _nutritionField(_carbs, 'Carbo (g)')),
                const SizedBox(width: 8),
                Expanded(child: _nutritionField(_fat, 'Gordura (g)')),
              ],
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'INGREDIENTES',
                    style: TextStyle(
                      fontSize: 15,
                      letterSpacing: 1,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () =>
                      setState(() => _ingredients.add(_IngredientDraft())),
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < _ingredients.length; i++) ...[
              Container(
                key: ValueKey(_ingredients[i]),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ingredients[i].name,
                            decoration: const InputDecoration(
                              labelText: 'Ingrediente',
                              isDense: true,
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Informe o ingrediente'
                                : null,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remover ingrediente',
                          onPressed: _ingredients.length <= 1
                              ? null
                              : () {
                                  final removed = _ingredients.removeAt(i);
                                  setState(() {});
                                  WidgetsBinding.instance.addPostFrameCallback(
                                    (_) => removed.dispose(),
                                  );
                                },
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _ingredients[i].amount,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Quantidade',
                              hintText: '150',
                              isDense: true,
                            ),
                            validator: (value) {
                              final amount = _number(value ?? '');
                              return amount == null ||
                                      amount <= 0 ||
                                      !amount.isFinite
                                  ? 'Quantidade > 0'
                                  : null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _ingredients[i].unit,
                            decoration: const InputDecoration(
                              labelText: 'Unidade',
                              hintText: 'g, ml, un',
                              isDense: true,
                            ),
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                ? 'Informe a unidade'
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _instructions,
              maxLines: 5,
              maxLength: 4000,
              decoration: const InputDecoration(
                labelText: 'Modo de preparo',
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
}
