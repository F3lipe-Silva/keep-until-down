import '../models/nutrition.dart';
import '../models/chicken_recipe_templates.dart';
import '../models/nutrition_goals.dart';
import '../models/nutrition_templates.dart';
import '../services/cloud_sync_service.dart';
import '../services/local_storage_service.dart';

/// Recipes and the calendar are persisted together so a deleted recipe cannot
/// reappear in a meal assignment after a local reload or cloud sync.
class NutritionRepository {
  NutritionRepository._();
  static final NutritionRepository _instance = NutritionRepository._();
  factory NutritionRepository() => _instance;

  final List<MealRecipe> _recipes = [];
  final Set<String> _hiddenDefaultRecipeIds = {};
  final List<PlannedMeal> _plannedMeals = [];
  final Map<String, Set<String>> _checkedShoppingItems = {};
  final Map<String, int> _waterByDay = {};
  final List<BodyMeasurement> _measurements = [];
  NutritionProfile? _profile;

  /// Bundled recipes are available immediately, even when offline. Only user
  /// edits and deletions are stored, so merely opening the app does not mark
  /// the guest account dirty or overwrite another account during cloud sync.
  List<MealRecipe> get recipes {
    final available = <String, MealRecipe>{
      for (final recipe in [
        ...obsidianRecipeTemplates,
        ...chickenRecipeTemplates,
      ])
        if (!_hiddenDefaultRecipeIds.contains(recipe.id)) recipe.id: recipe,
    };
    for (final recipe in _recipes) {
      available[recipe.id] = recipe;
    }
    final sorted = available.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(sorted);
  }

  List<PlannedMeal> get plannedMeals => List.unmodifiable(_plannedMeals);
  NutritionProfile? get profile => _profile;
  List<BodyMeasurement> get measurements => List.unmodifiable(_measurements);
  int waterFor(DateTime day) => _waterByDay[mealDateKey(day)] ?? 0;

  Future<void> load() async {
    final local = LocalStorageService();
    await local.initialize();
    final value = local.read('nutrition');
    _recipes.clear();
    _hiddenDefaultRecipeIds.clear();
    _plannedMeals.clear();
    _checkedShoppingItems.clear();
    _waterByDay.clear();
    _measurements.clear();
    _profile = null;
    if (value is! Map) return;

    if (value['profile'] is Map) {
      final candidate = NutritionProfile.fromJson(
        Map<String, dynamic>.from(value['profile'] as Map),
      );
      try {
        candidate.validate();
        _profile = candidate;
      } on ArgumentError {
        // Leave an invalid legacy profile unset without touching other data.
      }
    }
    if (value['measurements'] is List) {
      for (final raw in (value['measurements'] as List).whereType<Map>()) {
        final measurement = BodyMeasurement.fromJson(
          Map<String, dynamic>.from(raw),
        );
        if (measurement != null) {
          _measurements.removeWhere((item) => item.day == measurement.day);
          _measurements.add(measurement);
        }
      }
      _measurements.sort((a, b) => b.day.compareTo(a.day));
    }
    if (value['waterByDay'] is Map) {
      for (final entry in (value['waterByDay'] as Map).entries) {
        final amount = entry.value;
        if (entry.key is String &&
            RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(entry.key as String) &&
            amount is num &&
            amount >= 0 &&
            amount <= 20000) {
          _waterByDay[entry.key as String] = amount.toInt();
        }
      }
    }

    final rawRecipes = value['recipes'];
    if (rawRecipes is List) {
      final seen = <String>{};
      for (final item in rawRecipes.whereType<Map>()) {
        final recipe = MealRecipe.fromJson(Map<String, dynamic>.from(item));
        if (recipe.id.isNotEmpty &&
            recipe.name.trim().isNotEmpty &&
            seen.add(recipe.id)) {
          _recipes.add(recipe);
        }
      }
    }
    final hasDeletionHistory = value['hiddenDefaultRecipeIds'] is List;
    if (hasDeletionHistory) {
      _hiddenDefaultRecipeIds.addAll(
        (value['hiddenDefaultRecipeIds'] as List).whereType<String>(),
      );
    }
    // Before the automatic catalog, importing a pack saved its recipes in
    // full. A missing item from an imported pack might have been deleted.
    // Migrate that legacy state only once: new saves include an explicit list
    // of hidden IDs, even when empty. In particular, editing one default must
    // not hide all other default recipes on the next reload.
    if (!hasDeletionHistory) {
      final storedIds = _recipes.map((recipe) => recipe.id).toSet();
      for (final pack in [obsidianRecipeTemplates, chickenRecipeTemplates]) {
        if (pack.any((recipe) => storedIds.contains(recipe.id))) {
          _hiddenDefaultRecipeIds.addAll(
            pack
                .where((recipe) => !storedIds.contains(recipe.id))
                .map((r) => r.id),
          );
        }
      }
    }
    final known = recipes.map((recipe) => recipe.id).toSet();
    final rawMeals = value['plannedMeals'];
    if (rawMeals is List) {
      for (final item in rawMeals.whereType<Map>()) {
        final meal = PlannedMeal.fromJson(Map<String, dynamic>.from(item));
        if (meal != null && known.contains(meal.recipeId)) {
          _plannedMeals.removeWhere(
            (entry) => entry.day == meal.day && entry.slot == meal.slot,
          );
          _plannedMeals.add(meal);
        }
      }
    }
    _recipes.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    final savedChecks = value['checkedShoppingItems'];
    if (savedChecks is Map) {
      for (final entry in savedChecks.entries) {
        if (entry.key is! String || entry.value is! List) continue;
        final items = (entry.value as List).whereType<String>().toSet();
        if (items.isNotEmpty) {
          _checkedShoppingItems[entry.key as String] = items;
        }
      }
    }
    _pruneShoppingChecks();
  }

  MealRecipe? recipeById(String id) {
    for (final recipe in _recipes) {
      if (recipe.id == id) return recipe;
    }
    if (_hiddenDefaultRecipeIds.contains(id)) return null;
    for (final recipe in [
      ...obsidianRecipeTemplates,
      ...chickenRecipeTemplates,
    ]) {
      if (recipe.id == id) return recipe;
    }
    return null;
  }

  Future<void> saveProfile(NutritionProfile profile) async {
    profile.validate();
    _profile = profile;
    await _save();
  }

  Future<void> setWater(DateTime day, int milliliters) async {
    if (milliliters < 0 || milliliters > 20000) {
      throw ArgumentError('Quantidade de água inválida');
    }
    final key = mealDateKey(day);
    if (milliliters == 0) {
      _waterByDay.remove(key);
    } else {
      _waterByDay[key] = milliliters;
    }
    await _save();
  }

  Future<void> saveMeasurement(BodyMeasurement measurement) async {
    final decoded = BodyMeasurement.fromJson(measurement.toJson());
    if (decoded == null ||
        [
          measurement.waistCm,
          measurement.armCm,
          measurement.thighCm,
          measurement.chestCm,
          measurement.hipCm,
        ].any(
          (value) =>
              value != null && (!value.isFinite || value <= 0 || value > 300),
        )) {
      throw ArgumentError('Confira a data, o peso e as medidas');
    }
    final latestBefore = _measurements.isEmpty ? null : _measurements.first.day;
    _measurements.removeWhere((entry) => entry.day == measurement.day);
    _measurements.add(measurement);
    _measurements.sort((a, b) => b.day.compareTo(a.day));
    if (_profile != null &&
        (latestBefore == null ||
            measurement.day.compareTo(latestBefore) >= 0)) {
      _profile = _profile!.copyWith(weightKg: measurement.weightKg);
    }
    await _save();
  }

  Future<void> deleteMeasurement(String day) async {
    _measurements.removeWhere((entry) => entry.day == day);
    await _save();
  }

  PlannedMeal? mealFor(DateTime day, MealSlot slot) {
    final key = mealDateKey(day);
    for (final meal in _plannedMeals) {
      if (meal.day == key && meal.slot == slot) return meal;
    }
    return null;
  }

  Future<void> saveRecipe(MealRecipe recipe) async {
    if (recipe.id.trim().isEmpty ||
        recipe.name.trim().isEmpty ||
        recipe.servings < 1 ||
        recipe.preparationMinutes < 0 ||
        [
          recipe.calories,
          recipe.proteinGrams,
          recipe.carbsGrams,
          recipe.fatGrams,
        ].any((n) => n != null && (!n.isFinite || n < 0)) ||
        recipe.ingredients.any(
          (i) =>
              i.name.trim().isEmpty ||
              !i.quantity.isFinite ||
              i.quantity <= 0 ||
              i.unit.trim().isEmpty,
        )) {
      throw ArgumentError(
        'Receita com nome, porções ou ingredientes inválidos',
      );
    }
    final index = _recipes.indexWhere((item) => item.id == recipe.id);
    if (index == -1) {
      _recipes.add(recipe);
    } else {
      _recipes[index] = recipe;
    }
    _hiddenDefaultRecipeIds.remove(recipe.id);
    _recipes.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    _pruneShoppingChecks();
    await _save();
  }

  Future<void> deleteRecipe(String id) async {
    _recipes.removeWhere((recipe) => recipe.id == id);
    if ([
      ...obsidianRecipeTemplates,
      ...chickenRecipeTemplates,
    ].any((recipe) => recipe.id == id)) {
      _hiddenDefaultRecipeIds.add(id);
    }
    _plannedMeals.removeWhere((meal) => meal.recipeId == id);
    _pruneShoppingChecks();
    await _save();
  }

  Future<void> setMeal(
    DateTime day,
    MealSlot slot,
    String recipeId, {
    int portions = 1,
    String note = '',
  }) async {
    if (recipeById(recipeId) == null || portions < 1 || portions > 100) {
      throw ArgumentError('Receita ou porções inválidas');
    }
    final key = mealDateKey(day);
    _plannedMeals.removeWhere((meal) => meal.day == key && meal.slot == slot);
    _plannedMeals.add(
      PlannedMeal(
        day: key,
        slot: slot,
        recipeId: recipeId,
        portions: portions,
        note: note.trim(),
      ),
    );
    _pruneShoppingChecks();
    await _save();
  }

  Future<void> removeMeal(DateTime day, MealSlot slot) async {
    final key = mealDateKey(day);
    _plannedMeals.removeWhere((meal) => meal.day == key && meal.slot == slot);
    _pruneShoppingChecks();
    await _save();
  }

  /// Copies meals into free slots only, preserving existing choices.
  Future<int> copyWeek(DateTime sourceWeek, DateTime destinationWeek) async {
    final from = DateTime.parse(_weekKey(sourceWeek));
    final to = DateTime.parse(_weekKey(destinationWeek));
    if (from == to) throw ArgumentError('Escolha semanas diferentes');

    final sourceMeals = List<PlannedMeal>.from(
      _plannedMeals.where((meal) {
        final day = DateTime.tryParse(meal.day);
        return day != null &&
            !day.isBefore(from) &&
            day.isBefore(from.add(const Duration(days: 7)));
      }),
    );
    var copied = 0;
    for (final meal in sourceMeals) {
      if (recipeById(meal.recipeId) == null) continue;
      final date = DateTime.parse(meal.day);
      final dayOffset = DateTime.utc(
        date.year,
        date.month,
        date.day,
      ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;
      final destinationDay = mealDateKey(to.add(Duration(days: dayOffset)));
      if (_plannedMeals.any(
        (item) => item.day == destinationDay && item.slot == meal.slot,
      )) {
        continue;
      }
      _plannedMeals.add(
        PlannedMeal(
          day: destinationDay,
          slot: meal.slot,
          recipeId: meal.recipeId,
          portions: meal.portions,
          note: meal.note,
        ),
      );
      copied++;
    }
    if (copied > 0) {
      _pruneShoppingChecks();
      await _save();
    }
    return copied;
  }

  String _weekKey(DateTime date) {
    final monday = DateTime(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: date.weekday - DateTime.monday));
    return mealDateKey(monday);
  }

  String shoppingItemKey(ShoppingIngredient item) =>
      '${_cleanName(item.name).toLowerCase()}|${item.unit.toLowerCase()}';

  Set<String> checkedShoppingKeys(DateTime weekStart) =>
      Set.unmodifiable(_checkedShoppingItems[_weekKey(weekStart)] ?? {});

  Future<void> setShoppingItemChecked(
    DateTime weekStart,
    ShoppingIngredient item,
    bool checked,
  ) async {
    final key = _weekKey(weekStart);
    if (!shoppingList(
      DateTime.parse(key),
    ).any((existing) => shoppingItemKey(existing) == shoppingItemKey(item))) {
      throw ArgumentError('Este ingrediente não está na lista de compras');
    }
    final items = _checkedShoppingItems.putIfAbsent(key, () => {});
    if (checked) {
      items.add(shoppingItemKey(item));
    } else {
      items.remove(shoppingItemKey(item));
    }
    if (items.isEmpty) _checkedShoppingItems.remove(key);
    await _save();
  }

  static String _cleanName(String name) =>
      name.trim().replaceAll(RegExp(r'\s+'), ' ');

  static (double, String) _normalizedAmount(double quantity, String unit) {
    final normalized = unit.trim().toLowerCase();
    return switch (normalized) {
      'kg' || 'quilo' || 'quilos' => (quantity * 1000, 'g'),
      'l' || 'litro' || 'litros' => (quantity * 1000, 'ml'),
      'grama' || 'gramas' => (quantity, 'g'),
      'mililitro' || 'mililitros' => (quantity, 'ml'),
      'unidade' || 'unidades' || 'unid' || 'und' => (quantity, 'un'),
      _ => (quantity, normalized),
    };
  }

  /// Converts cooked staples back to the dry quantity bought at the market.
  /// Yield factors are approximate: rice x3, beans x2.5, pasta x3.
  static (String, double, String) _purchaseQuantity(RecipeIngredient item) {
    final name = _cleanName(item.name);
    final (amount, unit) = _normalizedAmount(item.quantity, item.unit);
    if (unit == 'g') {
      switch (name.toLowerCase()) {
        case 'arroz cozido':
          return ('Arroz', amount / 3, unit);
        case 'arroz cru':
          return ('Arroz', amount, unit);
        case 'feijão cozido':
          return ('Feijão', amount / 2.5, unit);
        case 'feijão cru':
          return ('Feijão', amount, unit);
        case 'macarrão cozido':
          return ('Macarrão', amount / 3, unit);
        case 'macarrão cru':
          return ('Macarrão', amount, unit);
        case 'filé de frango cru':
          return ('Filé de peito de frango cru', amount, unit);
      }
    }
    return (name, amount, unit);
  }

  List<ShoppingIngredient> shoppingList(DateTime weekStart) {
    final start = DateTime.parse(_weekKey(weekStart));
    final end = start.add(const Duration(days: 7));
    final quantities = <String, double>{};
    final labels = <String, String>{};
    for (final meal in _plannedMeals) {
      final date = DateTime.tryParse(meal.day);
      if (date == null || date.isBefore(start) || !date.isBefore(end)) continue;
      final recipe = recipeById(meal.recipeId);
      if (recipe == null) continue;
      for (final ingredient in recipe.ingredients) {
        final (name, amount, unit) = _purchaseQuantity(ingredient);
        final key = '${name.toLowerCase()}|$unit';
        quantities.update(
          key,
          (current) => current + amount * meal.portions / recipe.servings,
          ifAbsent: () => amount * meal.portions / recipe.servings,
        );
        labels.putIfAbsent(key, () => name);
      }
    }
    return quantities.keys
        .map(
          (key) => ShoppingIngredient(
            name: labels[key]!,
            quantity: quantities[key]!,
            unit: key.split('|').last,
          ),
        )
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  void _pruneShoppingChecks() {
    for (final key in _checkedShoppingItems.keys.toList()) {
      final monday = DateTime.tryParse(key);
      if (monday == null) {
        _checkedShoppingItems.remove(key);
        continue;
      }
      final available = shoppingList(monday).map(shoppingItemKey).toSet();
      _checkedShoppingItems[key]!.removeWhere(
        (item) => !available.contains(item),
      );
      if (_checkedShoppingItems[key]!.isEmpty) {
        _checkedShoppingItems.remove(key);
      }
    }
  }

  Future<void> _save() async {
    await LocalStorageService().write('nutrition', {
      'profile': _profile?.toJson(),
      'measurements': _measurements.map((item) => item.toJson()).toList(),
      'waterByDay': _waterByDay,
      'recipes': _recipes.map((recipe) => recipe.toJson()).toList(),
      'hiddenDefaultRecipeIds': _hiddenDefaultRecipeIds.toList()..sort(),
      'plannedMeals': _plannedMeals.map((meal) => meal.toJson()).toList(),
      'checkedShoppingItems': _checkedShoppingItems.map(
        (week, items) => MapEntry(week, items.toList()..sort()),
      ),
    });
    CloudSyncService().scheduleSync();
  }
}
